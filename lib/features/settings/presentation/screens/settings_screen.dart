import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../controllers/settings_controller.dart';

/// Explanation language, subscription/upgrade, accessibility options (large
/// text, high contrast, dark mode), and notification preferences. Data
/// deletion lives in its own section, added in the hardening pass.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final isPro = ref.watch(isProProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(
              isPro ? Icons.workspace_premium : Icons.star_border,
              color: isPro ? Theme.of(context).colorScheme.primary : null,
            ),
            title: Text(isPro ? 'Officialese Pro' : 'Free plan'),
            subtitle: Text(
              isPro
                  ? 'Unlimited scans and every feature unlocked'
                  : 'Upgrade for unlimited scans and more',
            ),
            trailing: isPro ? null : const Icon(Icons.chevron_right),
            onTap: isPro ? null : () => context.push(AppRoutes.paywall),
          ),
          const ListTile(
            leading: Icon(Icons.family_restroom_outlined),
            title: Text('Family sharing'),
            subtitle: Text(
              'Share your Pro plan with your household — coming soon',
            ),
            enabled: false,
          ),
          const Divider(),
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
                if (code == null) return;
                final isProOnly = AppConstants.proExplanationLanguages.contains(
                  code,
                );
                if (isProOnly && !isPro) {
                  context.push(AppRoutes.paywall);
                  return;
                }
                controller.setExplanationLanguage(code);
              },
              items: [
                for (final code in AppConstants.allExplanationLanguages)
                  DropdownMenuItem(
                    value: code,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppConstants.explanationLanguageNames[code] ?? code,
                        ),
                        if (AppConstants.proExplanationLanguages.contains(
                              code,
                            ) &&
                            !isPro) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.lock_outline,
                            size: 14,
                            color: Theme.of(
                              context,
                            ).colorScheme.mutedSurface(180),
                          ),
                        ],
                      ],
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
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Deadline reminders'),
            subtitle: const Text(
              'Get a reminder a few days before a letter\'s deadline',
            ),
            value: settings.remindersEnabled,
            onChanged: controller.setRemindersEnabled,
          ),
        ],
      ),
    );
  }
}
