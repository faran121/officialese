import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../../letters/presentation/controllers/letter_session_controller.dart';
import '../../../letters/presentation/widgets/urgency_badge.dart';
import '../controllers/case_controller.dart';

/// Chronological view of every letter the user has confirmed belongs to the
/// same matter, so a multi-letter back-and-forth is easy to follow.
class CaseTimelineScreen extends ConsumerWidget {
  const CaseTimelineScreen({required this.letterId, super.key});

  final String letterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final caseState = ref.watch(caseControllerProvider);
    final recent = ref.watch(
      letterSessionControllerProvider.select((s) => s.recent),
    );

    final memberIds = caseState.caseMembersOf(letterId);
    final letters = recent.where((l) => memberIds.contains(l.id)).toList()
      ..sort((a, b) => a.analyzedAt.compareTo(b.analyzedAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Case timeline')),
      body: letters.length < 2
          ? const _NotLinkedYet()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: letters.length,
              itemBuilder: (context, index) => _TimelineEntry(
                letter: letters[index],
                isFirst: index == 0,
                isLast: index == letters.length - 1,
              ),
            ),
    );
  }
}

class _NotLinkedYet extends StatelessWidget {
  const _NotLinkedYet();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_tree_outlined, size: 48, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              'This letter stands on its own',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'When you link letters that share a case, they appear here in '
              'order so you can follow the whole matter.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.mutedSurface(160)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineEntry extends ConsumerWidget {
  const _TimelineEntry({
    required this.letter,
    required this.isFirst,
    required this.isLast,
  });

  final AnalyzedLetter letter;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final analysis = letter.analysis;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The timeline rail.
          Column(
            children: [
              Expanded(
                child: Container(
                  width: 2,
                  color: isFirst ? Colors.transparent : cs.outlineVariant,
                ),
              ),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cs.primary,
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: isLast ? Colors.transparent : cs.outlineVariant,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text(analysis.issuingBody),
                  subtitle: Text(
                    '${_formatDate(letter.analyzedAt)} · '
                    '${analysis.category.wireName.replaceAll('_', ' ')}',
                  ),
                  trailing: UrgencyBadge(tier: analysis.urgencyTier),
                  onTap: () {
                    ref
                        .read(letterSessionControllerProvider.notifier)
                        .open(letter);
                    context.push(AppRoutes.verdict);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
