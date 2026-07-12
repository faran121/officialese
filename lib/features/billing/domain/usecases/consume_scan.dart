import '../entities/subscription_tier.dart';

/// Result of attempting to consume one scan. When [allowed] is false the
/// count is deliberately left unchanged — mirroring the server's
/// `consume_scan` function, where a rejection rolls back the increment it
/// just made, so a denied attempt never eats into next month's quota.
class ScanConsumptionResult {
  const ScanConsumptionResult._({
    required this.allowed,
    required this.newCount,
  });

  factory ScanConsumptionResult.allowed(int newCount) =>
      ScanConsumptionResult._(allowed: true, newCount: newCount);

  factory ScanConsumptionResult.denied(int currentCount) =>
      ScanConsumptionResult._(allowed: false, newCount: currentCount);

  final bool allowed;
  final int newCount;
}

/// Pure business rule for the free-tier scan cap: Pro is unlimited; Free is
/// capped at [freeMonthlyLimit] scans per calendar month. This is the
/// client-side mirror of the atomic `consume_scan` Postgres function — same
/// rule, same rollback-on-deny behavior, applied locally while running
/// mock-first.
class ConsumeScan {
  const ConsumeScan();

  ScanConsumptionResult call({
    required SubscriptionTier tier,
    required int currentCount,
    required int freeMonthlyLimit,
  }) {
    if (tier == SubscriptionTier.pro) {
      return ScanConsumptionResult.allowed(currentCount + 1);
    }
    final nextCount = currentCount + 1;
    if (nextCount > freeMonthlyLimit) {
      return ScanConsumptionResult.denied(currentCount);
    }
    return ScanConsumptionResult.allowed(nextCount);
  }
}
