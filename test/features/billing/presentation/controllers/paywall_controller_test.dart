import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/billing/presentation/controllers/paywall_controller.dart';
import 'package:officialese/services/analytics/analytics_service.dart';
import 'package:officialese/services/billing/billing_service.dart';

void main() {
  group('PaywallController', () {
    test(
      'purchase grants entitlement, logs analytics, and clears state',
      () async {
        final billing = MockBillingService();
        final analytics = MockAnalyticsService();
        final container = ProviderContainer(
          overrides: [
            billingServiceProvider.overrideWithValue(billing),
            analyticsServiceProvider.overrideWithValue(analytics),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(paywallControllerProvider.notifier)
            .purchase('pro_monthly');

        expect(
          container.read(paywallControllerProvider),
          const AsyncData<void>(null),
        );
        expect(await billing.isSubscribed(), isTrue);
        expect(
          analytics.logged.any((e) => e.$1 == 'purchase_completed'),
          isTrue,
        );
      },
    );

    test('a cancelled purchase returns to idle with no error', () async {
      final billing = _CancellingBillingService();
      final container = ProviderContainer(
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );
      addTearDown(container.dispose);

      await container
          .read(paywallControllerProvider.notifier)
          .purchase('pro_monthly');

      expect(container.read(paywallControllerProvider), isNull);
    });

    test('a billing failure surfaces as AsyncError', () async {
      final billing = _FailingBillingService();
      final container = ProviderContainer(
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );
      addTearDown(container.dispose);

      await container
          .read(paywallControllerProvider.notifier)
          .purchase('pro_monthly');

      expect(container.read(paywallControllerProvider), isA<AsyncError>());
    });

    test('restore updates state without requiring a purchase', () async {
      final billing = MockBillingService()..debugSetSubscribed(true);
      final container = ProviderContainer(
        overrides: [billingServiceProvider.overrideWithValue(billing)],
      );
      addTearDown(container.dispose);

      await container.read(paywallControllerProvider.notifier).restore();

      expect(
        container.read(paywallControllerProvider),
        const AsyncData<void>(null),
      );
    });
  });
}

class _CancellingBillingService extends MockBillingService {
  @override
  Future<bool?> purchase(String packageId) async => null;
}

class _FailingBillingService extends MockBillingService {
  @override
  Future<bool?> purchase(String packageId) async =>
      throw StateError('store unavailable');
}
