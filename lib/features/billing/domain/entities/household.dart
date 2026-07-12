/// Family-plan data model (scaffolding — see the Phase 6 migration). The
/// guardian invite/accept UX ships later; these entities exist now so the
/// schema and the client-side shape are designed together, and so a future
/// household screen has a stable model to build against.
enum HouseholdRole {
  owner('owner'),
  member('member');

  const HouseholdRole(this.wireName);

  final String wireName;

  static HouseholdRole fromWireName(String value) =>
      value == 'owner' ? HouseholdRole.owner : HouseholdRole.member;
}

enum HouseholdMemberStatus {
  invited('invited'),
  active('active'),
  removed('removed');

  const HouseholdMemberStatus(this.wireName);

  final String wireName;

  static HouseholdMemberStatus fromWireName(String value) => switch (value) {
    'active' => HouseholdMemberStatus.active,
    'removed' => HouseholdMemberStatus.removed,
    _ => HouseholdMemberStatus.invited,
  };
}

class Household {
  const Household({required this.id, required this.ownerId, this.name});

  final String id;
  final String ownerId;
  final String? name;
}

class HouseholdMember {
  const HouseholdMember({
    required this.id,
    required this.householdId,
    required this.profileId,
    required this.role,
    required this.status,
  });

  final String id;
  final String householdId;
  final String profileId;
  final HouseholdRole role;
  final HouseholdMemberStatus status;
}
