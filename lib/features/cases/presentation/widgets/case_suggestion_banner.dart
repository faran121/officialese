import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../controllers/case_controller.dart';

/// On the verdict screen, offers the user any proposed links for the current
/// letter. The user confirms (builds the case) or dismisses — the app never
/// links silently.
class CaseSuggestionBanner extends ConsumerWidget {
  const CaseSuggestionBanner({required this.letterId, super.key});

  final String letterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild when suggestions change.
    ref.watch(caseControllerProvider);
    final controller = ref.read(caseControllerProvider.notifier);
    final suggestions = controller.suggestionsFor(letterId);
    if (suggestions.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_tree_outlined, color: cs.onTertiaryContainer),
              const SizedBox(width: 8),
              Text(
                'Part of a bigger matter?',
                style: textTheme.titleSmall?.copyWith(
                  color: cs.onTertiaryContainer,
                ),
              ),
            ],
          ),
          for (final suggestion in suggestions) ...[
            const SizedBox(height: 12),
            Text(
              suggestion.reason,
              style: textTheme.bodyMedium?.copyWith(
                color: cs.onTertiaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => controller.confirm(suggestion),
                  icon: const Icon(Icons.link, size: 18),
                  label: const Text('Link them'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => controller.dismiss(suggestion),
                  child: const Text('Not related'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () =>
                context.push(AppRoutes.caseTimeline, extra: letterId),
            icon: const Icon(Icons.timeline, size: 18),
            label: const Text('View case timeline'),
          ),
        ],
      ),
    );
  }
}
