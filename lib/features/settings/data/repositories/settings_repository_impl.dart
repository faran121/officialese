import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// In-memory implementation. The provider's own default (mock-first wiring):
/// tests run against it deterministically with zero override boilerplate.
class InMemorySettingsRepository implements SettingsRepository {
  AppSettings _settings = const AppSettings();

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}

/// SharedPreferences-backed implementation, overridden in at app startup.
/// Settings are not sensitive values, so shared_preferences (not secure
/// storage) is the right home for them.
class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _keyLanguage = 'settings.explanation_language';
  static const _keyLargeText = 'settings.large_text';
  static const _keyHighContrast = 'settings.high_contrast';
  static const _keyDarkMode = 'settings.dark_mode';
  static const _keyOnboardingCompleted = 'settings.onboarding_completed';
  static const _keyRemindersEnabled = 'settings.reminders_enabled';

  @override
  Future<AppSettings> load() async {
    return AppSettings(
      explanationLanguage: _prefs.getString(_keyLanguage) ?? 'en',
      largeText: _prefs.getBool(_keyLargeText) ?? false,
      highContrast: _prefs.getBool(_keyHighContrast) ?? false,
      darkMode: _prefs.getBool(_keyDarkMode),
      onboardingCompleted: _prefs.getBool(_keyOnboardingCompleted) ?? false,
      remindersEnabled: _prefs.getBool(_keyRemindersEnabled) ?? true,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_keyLanguage, settings.explanationLanguage);
    await _prefs.setBool(_keyLargeText, settings.largeText);
    await _prefs.setBool(_keyHighContrast, settings.highContrast);
    await _prefs.setBool(_keyOnboardingCompleted, settings.onboardingCompleted);
    await _prefs.setBool(_keyRemindersEnabled, settings.remindersEnabled);
    final darkMode = settings.darkMode;
    if (darkMode == null) {
      await _prefs.remove(_keyDarkMode);
    } else {
      await _prefs.setBool(_keyDarkMode, darkMode);
    }
  }
}
