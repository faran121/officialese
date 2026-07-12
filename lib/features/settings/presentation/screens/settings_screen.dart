import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../controllers/settings_controller.dart';

/// Explanation language plus the accessibility options that must exist from
/// the start: large text, high contrast, dark mode. Subscription,
/// notification preferences, and data deletion arrive in later phases.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.translate),
            title: const Text('Explanation language'),
            subtitle: Text(
              AppConstants.explanationLanguageNames[settings
                      .explanationLanguage] ??
                  settings.explanationLanguage,
            ),
            trailing: DropdownButton<String>(
              value: settings.explanationLanguage,
              underline: const SizedBox.shrink(),
              onChanged: (code) {
                if (code != null) controller.setExplanationLanguage(code);
              },
              items: [
                for (final code in AppConstants.freeExplanationLanguages)
                  DropdownMenuItem(
                    value: code,
                    child: Text(
                      AppConstants.explanationLanguageNames[code] ?? code,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.text_increase),
            title: const Text('Large text'),
            subtitle: const Text('Bigger type everywhere in the app'),
            value: settings.largeText,
            onChanged: controller.setLargeText,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.contrast),
            title: const Text('High contrast'),
            subtitle: const Text('Stronger colors for easier reading'),
            value: settings.highContrast,
            onChanged: controller.setHighContrast,
          ),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Appearance'),
            trailing: SegmentedButton<bool?>(
              segments: const [
                ButtonSegment(value: null, label: Text('Auto')),
                ButtonSegment(value: false, label: Text('Light')),
                ButtonSegment(value: true, label: Text('Dark')),
              ],
              selected: {settings.darkMode},
              onSelectionChanged: (selection) =>
                  controller.setDarkMode(selection.first),
            ),
          ),
        ],
      ),
    );
  }
}
