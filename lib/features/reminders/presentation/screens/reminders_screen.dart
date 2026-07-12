import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme.dart';
import '../../../letters/presentation/controllers/letter_session_controller.dart';
import '../../domain/entities/reminder.dart';
import '../controllers/reminders_controller.dart';

/// Upcoming deadlines across all letters, each tappable back to its verdict
/// when the letter is still in this session.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: reminders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              "Your reminders couldn't be loaded.",
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (all) {
          final upcoming = all.where((r) => r.isUpcoming).toList()
            ..sort((a, b) => a.deadline.compareTo(b.deadline));
          if (upcoming.isEmpty) return const _EmptyReminders();
          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              for (final reminder in upcoming)
                _ReminderTile(reminder: reminder),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyReminders extends StatelessWidget {
  const _EmptyReminders();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none, size: 48, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              'No upcoming deadlines',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'When a scanned letter has a deadline, a reminder is set '
              'automatically before it passes.',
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

class _ReminderTile extends ConsumerWidget {
  const _ReminderTile({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysLeft = reminder.deadline.difference(DateTime.now()).inDays;
    final cs = Theme.of(context).colorScheme;
    // Tappable back to the verdict only while the letter is in this session.
    final letter = ref
        .watch(letterSessionControllerProvider.select((s) => s.recent))
        .where((l) => l.id == reminder.letterId)
        .firstOrNull;

    return Card(
      child: ListTile(
        leading: Icon(Icons.schedule, color: cs.primary),
        title: Text(reminder.issuingBody),
        subtitle: Text(
          '${reminder.categoryWireName.replaceAll('_', ' ')} · '
          '${daysLeft <= 0 ? 'due today' : '$daysLeft days left'}',
        ),
        trailing: IconButton(
          tooltip: 'Cancel reminder',
          icon: const Icon(Icons.notifications_off_outlined),
          onPressed: () => ref
              .read(remindersControllerProvider.notifier)
              .cancel(reminder.id),
        ),
        onTap: letter == null
            ? null
            : () {
                ref.read(letterSessionControllerProvider.notifier).open(letter);
                context.push(AppRoutes.verdict);
              },
      ),
    );
  }
}
