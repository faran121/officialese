import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'features/settings/data/repositories/settings_repository_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsRepository = SharedPreferencesSettingsRepository(prefs);
  // Loaded before runApp so the first frame routes correctly (onboarding vs
  // home) with no async flash.
  final initialSettings = await settingsRepository.load();

  // The single place where mock-first provider defaults are overridden to
  // real implementations. Supabase/Firebase/RevenueCat initialization and
  // their overrides land here in later phases, gated on real config.
  final overrides = <Override>[
    settingsRepositoryProvider.overrideWithValue(settingsRepository),
    initialSettingsProvider.overrideWithValue(initialSettings),
  ];

  runApp(
    UncontrolledProviderScope(
      container: ProviderContainer(overrides: overrides),
      child: const OfficialeseApp(),
    ),
  );
}
