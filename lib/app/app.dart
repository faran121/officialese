import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../features/settings/presentation/controllers/settings_controller.dart';
import 'router.dart';
import 'theme.dart';

class OfficialeseApp extends ConsumerWidget {
  const OfficialeseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final largeText = ref.watch(
      settingsControllerProvider.select((s) => s.largeText),
    );
    final highContrast = ref.watch(
      settingsControllerProvider.select((s) => s.highContrast),
    );
    final darkMode = ref.watch(
      settingsControllerProvider.select((s) => s.darkMode),
    );

    return MaterialApp.router(
      title: AppConstants.appName,
      routerConfig: router,
      theme: AppTheme.light(highContrast: highContrast),
      darkTheme: AppTheme.dark(highContrast: highContrast),
      themeMode: switch (darkMode) {
        null => ThemeMode.system,
        true => ThemeMode.dark,
        false => ThemeMode.light,
      },
      builder: (context, child) {
        // The in-app large-text option multiplies the user's OS-level text
        // scale rather than replacing it, capped to keep layouts usable.
        final media = MediaQuery.of(context);
        final appScale = largeText ? AppConstants.largeTextScale : 1.0;
        final combined = (media.textScaler.scale(1.0) * appScale).clamp(
          0.5,
          3.0,
        );
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(combined)),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
