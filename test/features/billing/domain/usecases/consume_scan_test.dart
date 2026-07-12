import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/billing/domain/entities/subscription_tier.dart';
import 'package:officialese/features/billing/domain/usecases/consume_scan.dart';

void main() {
  const consumeScan = ConsumeScan();

  group('ConsumeScan', () {
    test(
      'allows a free-tier scan under the limit and increments the count',
      () {
        final result = consumeScan(
          tier: SubscriptionTier.free,
          currentCount: 2,
          freeMonthlyLimit: 5,
        );
        expect(result.allowed, isTrue);
        expect(result.newCount, 3);
      },
    );

    test('allows the exact limit-reaching scan', () {
      final result = consumeScan(
        tier: SubscriptionTier.free,
        currentCount: 4,
        freeMonthlyLimit: 5,
      );
      expect(result.allowed, isTrue);
      expect(result.newCount, 5);
    });

    test(
      'denies a free-tier scan once the limit is reached, leaving the '
      'count unchanged (rollback-on-deny, mirroring the server function)',
      () {
        final result = consumeScan(
          tier: SubscriptionTier.free,
          currentCount: 5,
          freeMonthlyLimit: 5,
        );
        expect(result.allowed, isFalse);
        expect(result.newCount, 5);
      },
    );

    test('Pro is unlimited regardless of count or limit', () {
      final result = consumeScan(
        tier: SubscriptionTier.pro,
        currentCount: 999,
        freeMonthlyLimit: 5,
      );
      expect(result.allowed, isTrue);
      expect(result.newCount, 1000);
    });
  });
}
