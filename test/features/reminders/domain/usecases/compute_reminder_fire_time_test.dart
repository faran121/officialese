import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/reminders/domain/usecases/compute_reminder_fire_time.dart';

void main() {
  const compute = ComputeReminderFireTime();
  final now = DateTime(2026, 7, 12, 14, 30);

  group('ComputeReminderFireTime', () {
    test('fires 3 days before the deadline at 09:00', () {
      final fireAt = compute(deadline: DateTime(2026, 7, 26), now: now);
      expect(fireAt, DateTime(2026, 7, 23, 9));
    });

    test('falls back to one hour from now when the lead time has passed', () {
      final fireAt = compute(deadline: DateTime(2026, 7, 14), now: now);
      expect(fireAt, now.add(const Duration(hours: 1)));
    });

    test('never fires after the deadline itself', () {
      // Deadline in 30 minutes: the one-hour fallback would land past it.
      final fireAt = compute(
        deadline: now.add(const Duration(minutes: 30)),
        now: now,
      );
      expect(fireAt, isNull);
    });

    test('a passed deadline gets no reminder', () {
      expect(compute(deadline: DateTime(2026, 7, 1), now: now), isNull);
      expect(compute(deadline: now, now: now), isNull);
    });
  });
}
