import '../entities/reminder.dart';

/// Persistence boundary for reminders. Notification scheduling is the
/// [NotificationService]'s job; this only stores the records.
abstract interface class ReminderRepository {
  Future<List<Reminder>> loadAll();
  Future<void> save(Reminder reminder);
  Future<void> delete(String reminderId);
}
