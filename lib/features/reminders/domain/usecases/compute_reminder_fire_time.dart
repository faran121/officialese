/// How far ahead of a deadline the reminder fires.
const reminderLeadTime = Duration(days: 3);

/// Local hour of day reminders fire at.
const reminderHourOfDay = 9;

/// The business rule for when a deadline reminder fires:
///
/// - Normally [reminderLeadTime] before the deadline, at 09:00 local.
/// - If that moment has already passed (the deadline is close), fall back to
///   one hour from now, so a close deadline still gets a heads-up.
/// - A deadline that has already passed gets NO reminder — returns null.
///   Reminding someone about a missed deadline creates panic, not help.
class ComputeReminderFireTime {
  const ComputeReminderFireTime();

  DateTime? call({required DateTime deadline, required DateTime now}) {
    if (!deadline.isAfter(now)) return null;

    final lead = deadline.subtract(reminderLeadTime);
    final candidate = DateTime(
      lead.year,
      lead.month,
      lead.day,
      reminderHourOfDay,
    );
    if (candidate.isAfter(now)) return candidate;

    final fallback = now.add(const Duration(hours: 1));
    // Never remind after the deadline itself.
    return fallback.isBefore(deadline) ? fallback : null;
  }
}
