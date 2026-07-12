import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/services/billing/billing_service.dart';

void main() {
  group('MockBillingService', () {
    test('starts unsubscribed', () async {
      final service = MockBillingService();
      expect(await service.isSubscribed(), isFalse);
    });

    test('entitlementChanges replays the current value to a fresh listener, '
        'then live updates', () async {
      final service = MockBillingService();
      service.debugSetSubscribed(true);

      // A listener that subscribes AFTER the change still sees it —
      // broadcast streams alone would silently drop this.
      final first = await service.entitlementChanges().first;
      expect(first, isTrue);
    });

    test('purchase grants entitlement and emits it on the stream', () async {
      final service = MockBillingService();
      final events = <bool>[];
      final subscription = service.entitlementChanges().listen(events.add);
      await Future<void>.delayed(Duration.zero);

      final result = await service.purchase('pro_monthly');

      expect(result, isTrue);
      expect(await service.isSubscribed(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(events, contains(true));
      await subscription.cancel();
    });

    test('restorePurchases reflects the current entitlement', () async {
      final service = MockBillingService();
      expect(await service.restorePurchases(), isFalse);
      service.debugSetSubscribed(true);
      expect(await service.restorePurchases(), isTrue);
    });

    test('fetchPackages returns non-empty display-ready packages', () async {
      final service = MockBillingService();
      final packages = await service.fetchPackages();
      expect(packages, isNotEmpty);
      for (final package in packages) {
        expect(package.id, isNotEmpty);
        expect(package.priceLabel, isNotEmpty);
      }
    });
  });
}
