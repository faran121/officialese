import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../domain/entities/app_settings.dart';

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Owns app settings state. Exposes narrow intents only — no BuildContext,
/// no broad setState escape hatch.
class SettingsController extends Notifier<AppSettings> {
  var _userModified = false;

  @override
  AppSettings build() {
    // Async load kicked off from build; state starts at defaults and is
    // replaced once persistence resolves.
    unawaited(_load());
    return const AppSettings();
  }

  Future<void> _load() async {
    final loaded = await ref.read(settingsRepositoryProvider).load();
    // A user intent that ran while the load was in flight wins over the
    // persisted snapshot — never stomp fresher state with older data.
    if (!_userModified) {
      state = loaded;
    }
  }

  Future<void> setExplanationLanguage(String languageCode) =>
      _update(state.copyWith(explanationLanguage: languageCode));

  Future<void> setLargeText(bool enabled) =>
      _update(state.copyWith(largeText: enabled));

  Future<void> setHighContrast(bool enabled) =>
      _update(state.copyWith(highContrast: enabled));

  Future<void> setDarkMode(bool? enabled) =>
      _update(state.copyWith(darkMode: () => enabled));

  Future<void> _update(AppSettings next) async {
    _userModified = true;
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }
}
