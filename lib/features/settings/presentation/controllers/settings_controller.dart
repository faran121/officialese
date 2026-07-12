import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../domain/entities/app_settings.dart';

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Owns app settings state. Exposes narrow intents only — no BuildContext,
/// no broad setState escape hatch.
///
/// The starting state is the snapshot main.dart loads from persistence
/// before runApp (plain defaults in tests), so there is no async load here
/// and therefore no load-vs-intent race: every later change flows through
/// an intent and is written back to the repository.
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> setExplanationLanguage(String languageCode) =>
      _update(state.copyWith(explanationLanguage: languageCode));

  Future<void> setLargeText(bool enabled) =>
      _update(state.copyWith(largeText: enabled));

  Future<void> setHighContrast(bool enabled) =>
      _update(state.copyWith(highContrast: enabled));

  Future<void> setDarkMode(bool? enabled) =>
      _update(state.copyWith(darkMode: () => enabled));

  Future<void> setRemindersEnabled(bool enabled) =>
      _update(state.copyWith(remindersEnabled: enabled));

  /// Marks onboarding done, persisting the language chosen on its first
  /// screen in the same write.
  Future<void> completeOnboarding({required String explanationLanguage}) =>
      _update(
        state.copyWith(
          explanationLanguage: explanationLanguage,
          onboardingCompleted: true,
        ),
      );

  Future<void> _update(AppSettings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }
}
