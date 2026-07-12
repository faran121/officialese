import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';
import 'package:officialese/features/settings/presentation/controllers/settings_controller.dart';

void main() {
  group('SettingsController', () {
    test('starts with defaults before persistence resolves', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(settingsControllerProvider), const AppSettings());
    });

    test('applies persisted settings once the async load resolves', () async {
      final repo = InMemorySettingsRepository();
      await repo.save(const AppSettings(explanationLanguage: 'ur'));
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      expect(container.read(settingsControllerProvider), const AppSettings());

      // Let the load kicked off from build() resolve.
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(settingsControllerProvider).explanationLanguage,
        'ur',
      );
    });

    test('a user intent during the initial load is never stomped', () async {
      final repo = InMemorySettingsRepository();
      await repo.save(const AppSettings(explanationLanguage: 'ur'));
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Change language while the initial load is still in flight.
      await container
          .read(settingsControllerProvider.notifier)
          .setExplanationLanguage('de');
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(settingsControllerProvider).explanationLanguage,
        'de',
      );
    });

    test('setExplanationLanguage updates state and persists', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(settingsControllerProvider.notifier)
          .setExplanationLanguage('de');

      expect(
        container.read(settingsControllerProvider).explanationLanguage,
        'de',
      );
      final persisted = await container.read(settingsRepositoryProvider).load();
      expect(persisted.explanationLanguage, 'de');
    });

    test('accessibility toggles update state independently', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(settingsControllerProvider.notifier);
      await controller.setLargeText(true);
      await controller.setHighContrast(true);

      final state = container.read(settingsControllerProvider);
      expect(state.largeText, isTrue);
      expect(state.highContrast, isTrue);
      expect(state.explanationLanguage, 'en');
    });

    test('setDarkMode(null) returns to following the system', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(settingsControllerProvider.notifier);
      await controller.setDarkMode(true);
      expect(container.read(settingsControllerProvider).darkMode, isTrue);

      await controller.setDarkMode(null);
      expect(container.read(settingsControllerProvider).darkMode, isNull);
    });
  });
}
