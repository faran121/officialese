-- Family plan data model (Phase 6 scaffolding). Covers a payer plus linked
-- family members, so a Pro subscriber can share entitlement with a
-- household. Only the data model ships now — the guardian invite/accept UX
-- is a later build; this migration must not block or alter any behavior for
-- users who never touch it (no household means every RLS policy below
-- simply never matches, and existing per-user policies on documents /
-- reminders / etc. are untouched).

create table public.households (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  name text,
  created_at timestamptz not null default now()
);

alter table public.households enable row level security;

create table public.household_members (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  role text not null default 'member'
    check (role in ('owner', 'member')),
  status text not null default 'invited'
    check (status in ('invited', 'active', 'removed')),
  invited_at timestamptz not null default now(),
  joined_at timestamptz,
  constraint household_members_unique_profile unique (household_id, profile_id)
);

create index household_members_profile_id_idx
  on public.household_members (profile_id);

alter table public.household_members enable row level security;

-- A profile belongs to at most one household at a time (the payer's).
-- Nullable so the vast majority of users — on no household — are entirely
-- unaffected; this column has no default and no backfill.
alter table public.profiles
  add column household_id uuid references public.households (id) on delete set null;

-- Members can see their own household and its (active) roster; only the
-- owner can invite or remove — enforced via a security definer function
-- rather than a self-referential RLS policy, which Postgres does not allow
-- directly on the same table.
create or replace function public.is_household_owner(target_household_id uuid)
returns boolean
language sql
security definer
stable
as $$
  select exists (
    select 1 from public.households
    where id = target_household_id and owner_id = auth.uid()
  );
$$;

create policy "households_select_member" on public.households
  for select using (
    owner_id = auth.uid()
    or exists (
      select 1 from public.household_members m
      where m.household_id = households.id
        and m.profile_id = auth.uid()
        and m.status = 'active'
    )
  );

create policy "households_insert_owner" on public.households
  for insert with check (owner_id = auth.uid());

create policy "households_delete_owner" on public.households
  for delete using (owner_id = auth.uid());

create policy "household_members_select_own_household" on public.household_members
  for select using (
    profile_id = auth.uid()
    or public.is_household_owner(household_id)
  );

create policy "household_members_insert_owner_only" on public.household_members
  for insert with check (public.is_household_owner(household_id));

create policy "household_members_update_owner_only" on public.household_members
  for update using (public.is_household_owner(household_id));

create policy "household_members_delete_owner_only" on public.household_members
  for delete using (public.is_household_owner(household_id));
