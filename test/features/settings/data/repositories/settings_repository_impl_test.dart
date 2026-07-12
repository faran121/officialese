import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:officialese/features/settings/domain/entities/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const changed = AppSettings(
    explanationLanguage: 'ur',
    largeText: true,
    highContrast: true,
    darkMode: false,
    onboardingCompleted: true,
  );

  group('InMemorySettingsRepository', () {
    test('round-trips settings', () async {
      final repo = InMemorySettingsRepository();

      expect(await repo.load(), const AppSettings());

      await repo.save(changed);
      expect(await repo.load(), changed);
    });
  });

  group('SharedPreferencesSettingsRepository', () {
    test('returns defaults when nothing is stored', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPreferencesSettingsRepository(
        await SharedPreferences.getInstance(),
      );

      expect(await repo.load(), const AppSettings());
    });

    test('round-trips settings including forced light mode', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPreferencesSettingsRepository(
        await SharedPreferences.getInstance(),
      );

      await repo.save(changed);
      expect(await repo.load(), changed);
    });

    test('saving darkMode null clears a previously forced mode', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPreferencesSettingsRepository(
        await SharedPreferences.getInstance(),
      );

      await repo.save(changed);
      await repo.save(const AppSettings());

      final loaded = await repo.load();
      expect(loaded.darkMode, isNull);
    });
  });
}
