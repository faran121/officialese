-- Officialese initial schema
-- Documents are sensitive: official letters carry ID numbers, case references,
-- addresses, and financial figures. Every table is protected by RLS so a user
-- can only ever touch their own rows, and deletion cascades so the in-app
-- "delete this document and its data" action truly removes everything.

-- ---------------------------------------------------------------------------
-- profiles
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  preferred_explanation_language text not null default 'en',
  subscription_tier text not null default 'free'
    check (subscription_tier in ('free', 'pro')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "profiles_select_own" on public.profiles
  for select using (auth.uid() = id);
create policy "profiles_insert_own" on public.profiles
  for insert with check (auth.uid() = id);
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id);
create policy "profiles_delete_own" on public.profiles
  for delete using (auth.uid() = id);

-- subscription_tier is entitlement state: only a trusted server process (the
-- RevenueCat webhook Edge Function using the service role) may change it. RLS
-- cannot compare old vs new rows, so enforce it with a before-update trigger.
create or replace function public.protect_profile_entitlements()
returns trigger
language plpgsql
security definer
as $$
begin
  if auth.uid() is not null
     and new.subscription_tier is distinct from old.subscription_tier then
    raise exception 'subscription_tier can only be changed by the server';
  end if;
  return new;
end;
$$;

create trigger profiles_protect_entitlements
  before update on public.profiles
  for each row execute function public.protect_profile_entitlements();

-- Auto-create a profile row when a user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'display_name')
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- documents
-- ---------------------------------------------------------------------------
create table public.documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  storage_path text not null,
  original_language text,
  source text not null
    check (source in ('camera', 'file_upload', 'share_sheet')),
  category text not null default 'other'
    check (category in (
      'tax', 'fine', 'visa_immigration', 'bank', 'school',
      'debt_collection', 'insurance', 'legal_court', 'other'
    )),
  urgency_tier text not null default 'routine'
    check (urgency_tier in ('routine', 'action_needed', 'urgent')),
  issuing_body text,
  reference_number text,
  created_at timestamptz not null default now()
);

create index documents_user_id_idx on public.documents (user_id, created_at desc);
create index documents_reference_number_idx
  on public.documents (user_id, reference_number)
  where reference_number is not null;

alter table public.documents enable row level security;

create policy "documents_select_own" on public.documents
  for select using (auth.uid() = user_id);
create policy "documents_insert_own" on public.documents
  for insert with check (auth.uid() = user_id);
create policy "documents_update_own" on public.documents
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "documents_delete_own" on public.documents
  for delete using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- extracted_fields
-- ---------------------------------------------------------------------------
create table public.extracted_fields (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.documents (id) on delete cascade,
  field_type text not null
    check (field_type in ('deadline', 'amount', 'consequence', 'summary')),
  value text not null,
  -- The exact original-language snippet the value came from, so the user can
  -- verify it against their own letter. Mandatory for deadline and amount:
  -- never persist an unverifiable date or figure.
  source_snippet text,
  confidence numeric not null check (confidence >= 0 and confidence <= 1),
  created_at timestamptz not null default now(),
  constraint extracted_fields_snippet_required check (
    field_type not in ('deadline', 'amount') or source_snippet is not null
  )
);

create index extracted_fields_document_id_idx
  on public.extracted_fields (document_id);

alter table public.extracted_fields enable row level security;

create policy "extracted_fields_select_own" on public.extracted_fields
  for select using (
    exists (
      select 1 from public.documents d
      where d.id = document_id and d.user_id = auth.uid()
    )
  );
create policy "extracted_fields_insert_own" on public.extracted_fields
  for insert with check (
    exists (
      select 1 from public.documents d
      where d.id = document_id and d.user_id = auth.uid()
    )
  );
create policy "extracted_fields_delete_own" on public.extracted_fields
  for delete using (
    exists (
      select 1 from public.documents d
      where d.id = document_id and d.user_id = auth.uid()
    )
  );

-- ---------------------------------------------------------------------------
-- explanations
-- ---------------------------------------------------------------------------
create table public.explanations (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.documents (id) on delete cascade,
  explanation_language text not null,
  verdict_summary text not null,
  full_explanation text not null,
  action_checklist text[] not null default '{}',
  consequence_if_ignored text,
  professional_consultation_recommended boolean not null default false,
  created_at timestamptz not null default now()
);

create index explanations_document_id_idx
  on public.explanations (document_id, explanation_language);

alter table public.explanations enable row level security;

create policy "explanations_select_own" on public.explanations
  for select using (
    exists (
      select 1 from public.documents d
      where d.id = document_id and d.user_id = auth.uid()
    )
  );
create policy "explanations_insert_own" on public.explanations
  for insert with check (
    exists (
      select 1 from public.documents d
      where d.id = document_id and d.user_id = auth.uid()
    )
  );
create policy "explanations_delete_own" on public.explanations
  for delete using (
    exists (
      select 1 from public.documents d
      where d.id = document_id and d.user_id = auth.uid()
    )
  );

-- ---------------------------------------------------------------------------
-- reminders
-- ---------------------------------------------------------------------------
create table public.reminders (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.documents (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  fire_at timestamptz not null,
  status text not null default 'scheduled'
    check (status in ('scheduled', 'sent', 'cancelled', 'dismissed')),
  created_at timestamptz not null default now()
);

create index reminders_user_id_idx on public.reminders (user_id, fire_at);

alter table public.reminders enable row level security;

create policy "reminders_select_own" on public.reminders
  for select using (auth.uid() = user_id);
create policy "reminders_insert_own" on public.reminders
  for insert with check (auth.uid() = user_id);
create policy "reminders_update_own" on public.reminders
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "reminders_delete_own" on public.reminders
  for delete using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- drafted_replies
-- ---------------------------------------------------------------------------
create table public.drafted_replies (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.documents (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  reply_language text not null,
  content text not null,
  status text not null default 'draft'
    check (status in ('draft', 'sent_by_user')),
  created_at timestamptz not null default now()
);

create index drafted_replies_document_id_idx
  on public.drafted_replies (document_id);

alter table public.drafted_replies enable row level security;

create policy "drafted_replies_select_own" on public.drafted_replies
  for select using (auth.uid() = user_id);
create policy "drafted_replies_insert_own" on public.drafted_replies
  for insert with check (auth.uid() = user_id);
create policy "drafted_replies_update_own" on public.drafted_replies
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "drafted_replies_delete_own" on public.drafted_replies
  for delete using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- case_links (user-confirmed links between letters in the same matter)
-- ---------------------------------------------------------------------------
create table public.case_links (
  id uuid primary key default gen_random_uuid(),
  document_id_a uuid not null references public.documents (id) on delete cascade,
  document_id_b uuid not null references public.documents (id) on delete cascade,
  relationship text not null
    check (relationship in ('same_case', 'follow_up')),
  created_at timestamptz not null default now(),
  constraint case_links_distinct_documents check (document_id_a <> document_id_b),
  constraint case_links_unique_pair unique (document_id_a, document_id_b)
);

alter table public.case_links enable row level security;

-- Both endpoints must belong to the caller: a link may never bridge into
-- another user's documents.
create policy "case_links_select_own" on public.case_links
  for select using (
    exists (
      select 1 from public.documents d
      where d.id = document_id_a and d.user_id = auth.uid()
    )
    and exists (
      select 1 from public.documents d
      where d.id = document_id_b and d.user_id = auth.uid()
    )
  );
create policy "case_links_insert_own" on public.case_links
  for insert with check (
    exists (
      select 1 from public.documents d
      where d.id = document_id_a and d.user_id = auth.uid()
    )
    and exists (
      select 1 from public.documents d
      where d.id = document_id_b and d.user_id = auth.uid()
    )
  );
create policy "case_links_delete_own" on public.case_links
  for delete using (
    exists (
      select 1 from public.documents d
      where d.id = document_id_a and d.user_id = auth.uid()
    )
    and exists (
      select 1 from public.documents d
      where d.id = document_id_b and d.user_id = auth.uid()
    )
  );

-- ---------------------------------------------------------------------------
-- Storage bucket for original letter images/PDFs (private; per-user prefix)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('letters', 'letters', false)
on conflict (id) do nothing;

create policy "letters_read_own" on storage.objects
  for select using (
    bucket_id = 'letters'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
create policy "letters_insert_own" on storage.objects
  for insert with check (
    bucket_id = 'letters'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
create policy "letters_delete_own" on storage.objects
  for delete using (
    bucket_id = 'letters'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ---------------------------------------------------------------------------
-- Atomic free-tier scan cap: check-and-count in one security definer function
-- so two concurrent scans racing for the last free slot cannot both win.
-- The cap applies going forward only; it never removes existing documents.
-- ---------------------------------------------------------------------------
create table public.scan_usage (
  user_id uuid not null references public.profiles (id) on delete cascade,
  month date not null,
  scan_count integer not null default 0,
  primary key (user_id, month)
);

alter table public.scan_usage enable row level security;

create policy "scan_usage_select_own" on public.scan_usage
  for select using (auth.uid() = user_id);
-- No insert/update policies: only consume_scan (security definer) writes here.

create or replace function public.consume_scan(free_monthly_limit integer)
returns integer
language plpgsql
security definer
as $$
declare
  current_month date := date_trunc('month', now())::date;
  tier text;
  used integer;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  select subscription_tier into tier
  from public.profiles where id = auth.uid();

  insert into public.scan_usage (user_id, month, scan_count)
  values (auth.uid(), current_month, 1)
  on conflict (user_id, month)
  do update set scan_count = public.scan_usage.scan_count + 1
  returning scan_count into used;

  if tier = 'free' and used > free_monthly_limit then
    -- Rolls back the increment above along with everything else.
    raise exception 'free_scan_limit_reached';
  end if;

  return used;
end;
$$;
