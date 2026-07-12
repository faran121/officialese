/// The calm three-tier verdict that leads every result. Ordered from least
/// to most urgent.
enum UrgencyTier {
  routine('routine'),
  actionNeeded('action_needed'),
  urgent('urgent');

  const UrgencyTier(this.wireName);

  /// Value used in the API contract and database.
  final String wireName;

  static UrgencyTier? fromWireName(String value) {
    for (final tier in values) {
      if (tier.wireName == value) return tier;
    }
    return null;
  }
}
