import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/billing/presentation/controllers/scan_usage_controller.dart';
import 'package:officialese/services/remote_config/remote_config_service.dart';

void main() {
  group('ScanUsageController', () {
    test('starts at 0 and reports the default free limit remaining', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(scanUsageControllerProvider.future);
      final controller = container.read(scanUsageControllerProvider.notifier);

      expect(controller.remainingFreeScans(isPro: false), 5);
      expect(controller.remainingFreeScans(isPro: true), isNull);
    });

    test('requestScan allows up to the free limit, then denies', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(scanUsageControllerProvider.future);
      final controller = container.read(scanUsageControllerProvider.notifier);

      for (var i = 0; i < 5; i++) {
        expect(await controller.requestScan(isPro: false), isTrue);
      }
      expect(await controller.requestScan(isPro: false), isFalse);
      expect(controller.remainingFreeScans(isPro: false), 0);

      // Persisted, not just in state.
      final persisted = await container
          .read(scanUsageRepositoryProvider)
          .loadFor(DateTime.now());
      expect(persisted.count, 5); // the denied 6th attempt never persisted
    });

    test('Pro never gets denied a scan', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(scanUsageControllerProvider.future);
      final controller = container.read(scanUsageControllerProvider.notifier);

      for (var i = 0; i < 20; i++) {
        expect(await controller.requestScan(isPro: true), isTrue);
      }
    });

    test('remote config can widen the free limit without a release', () async {
      final container = ProviderContainer(
        overrides: [
          remoteConfigServiceProvider.overrideWithValue(
            MockRemoteConfigService(
              overrides: {RemoteConfigKeys.freeMonthlyScanLimit: 10},
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(scanUsageControllerProvider.future);
      final controller = container.read(scanUsageControllerProvider.notifier);

      expect(controller.remainingFreeScans(isPro: false), 10);
    });
  });
}
