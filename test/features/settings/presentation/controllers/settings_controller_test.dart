import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/app/providers.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';
import 'package:officialese/features/settings/presentation/controllers/settings_controller.dart';

void main() {
  group('SettingsController', () {
    test('starts from defaults when no initial snapshot is seeded', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(settingsControllerProvider), const AppSettings());
    });

    test('starts from the seeded pre-runApp snapshot', () {
      const seeded = AppSettings(
        explanationLanguage: 'ur',
        onboardingCompleted: true,
      );
      final container = ProviderContainer(
        overrides: [initialSettingsProvider.overrideWithValue(seeded)],
      );
      addTearDown(container.dispose);

      expect(container.read(settingsControllerProvider), seeded);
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

    test('completeOnboarding persists the flag and the chosen language '
        'in one write', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(settingsControllerProvider.notifier)
          .completeOnboarding(explanationLanguage: 'es');

      final persisted = await container.read(settingsRepositoryProvider).load();
      expect(persisted.onboardingCompleted, isTrue);
      expect(persisted.explanationLanguage, 'es');
    });
  });
}
