import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/usecases/compute_reminder_fire_time.dart';

final remindersControllerProvider =
    AsyncNotifierProvider<RemindersController, List<Reminder>>(
      RemindersController.new,
    );

/// Owns the reminder list: loads persisted reminders, schedules one when a
/// letter with a confident future deadline is analyzed, and cancels on
/// request. Notification scheduling always mirrors the stored records.
class RemindersController extends AsyncNotifier<List<Reminder>> {
  static const _computeFireTime = ComputeReminderFireTime();

  @override
  Future<List<Reminder>> build() =>
      ref.read(reminderRepositoryProvider).loadAll();

  /// Schedules a deadline reminder for [letter] if — and only if — it has a
  /// deadline that is confident, parseable, and still in the future. Low
  /// confidence means the date itself is unverified: reminding about an
  /// unverified date would present a guess as fact.
  Future<void> scheduleForLetter(AnalyzedLetter letter) async {
    final remindersEnabled = ref.read(
      settingsControllerProvider.select((s) => s.remindersEnabled),
    );
    if (!remindersEnabled) return;

    final deadline = letter.analysis.deadline;
    final date = deadline?.dateValue;
    if (deadline == null || deadline.isLowConfidence || date == null) return;

    final fireAt = _computeFireTime(deadline: date, now: DateTime.now());
    if (fireAt == null) return;

    final existing = state.value ?? const [];
    // One reminder per letter; re-analyzing replaces it.
    final reminder = Reminder(
      id: 'reminder_${letter.id}',
      letterId: letter.id,
      issuingBody: letter.analysis.issuingBody,
      categoryWireName: letter.analysis.category.wireName,
      deadline: date,
      fireAt: fireAt,
      status: ReminderStatus.scheduled,
    );

    await ref.read(reminderRepositoryProvider).save(reminder);
    await ref
        .read(notificationServiceProvider)
        .schedule(
          id: reminder.id.hashCode,
          title: 'Deadline coming up',
          body:
              '${reminder.issuingBody}: deadline on '
              '${_formatDate(reminder.deadline)}. Open Officialese for '
              'what to do.',
          fireAt: fireAt,
        );

    state = AsyncValue.data([
      reminder,
      ...existing.where((r) => r.id != reminder.id),
    ]);
    await ref
        .read(analyticsServiceProvider)
        .logEvent(
          'reminder_scheduled',
          parameters: {'category': reminder.categoryWireName},
        );
  }

  Future<void> cancel(String reminderId) async {
    final existing = state.value ?? const [];
    final reminder = existing.where((r) => r.id == reminderId).firstOrNull;
    if (reminder == null) return;

    final cancelled = reminder.copyWith(status: ReminderStatus.cancelled);
    await ref.read(reminderRepositoryProvider).save(cancelled);
    await ref.read(notificationServiceProvider).cancel(reminder.id.hashCode);

    state = AsyncValue.data([
      for (final r in existing) r.id == reminderId ? cancelled : r,
    ]);
  }

  /// Permanently removes the reminder for [letterId] (if any) and cancels
  /// its notification — used when the user deletes that letter. Unlike
  /// [cancel], this truly erases the record rather than marking it
  /// cancelled, since the letter it refers to is gone too.
  Future<void> deleteForLetter(String letterId) async {
    final existing = state.value ?? const [];
    final reminder = existing.where((r) => r.letterId == letterId).firstOrNull;
    if (reminder == null) return;

    await ref.read(reminderRepositoryProvider).delete(reminder.id);
    await ref.read(notificationServiceProvider).cancel(reminder.id.hashCode);

    state = AsyncValue.data(
      existing.where((r) => r.id != reminder.id).toList(),
    );
  }

  /// Permanently removes every reminder and cancels every pending
  /// notification — the reminders half of "delete all my data".
  Future<void> deleteAll() async {
    final existing = state.value ?? const [];
    for (final reminder in existing) {
      await ref.read(notificationServiceProvider).cancel(reminder.id.hashCode);
    }
    await ref.read(reminderRepositoryProvider).deleteAll();
    state = const AsyncValue.data([]);
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
