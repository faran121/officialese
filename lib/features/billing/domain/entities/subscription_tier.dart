enum SubscriptionTier {
  free('free'),
  pro('pro');

  const SubscriptionTier(this.wireName);

  final String wireName;

  static SubscriptionTier fromWireName(String value) =>
      value == 'pro' ? SubscriptionTier.pro : SubscriptionTier.free;
}
