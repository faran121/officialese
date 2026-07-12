import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/reminders/data/models/reminder_dto.dart';
import 'package:officialese/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:officialese/features/reminders/domain/entities/reminder.dart';
import 'package:officialese/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Reminder _reminder(
  String id, {
  ReminderStatus status = ReminderStatus.scheduled,
}) {
  return Reminder(
    id: id,
    letterId: 'letter_$id',
    issuingBody: 'Finanzamt Musterstadt',
    categoryWireName: 'tax',
    deadline: DateTime(2026, 8, 15),
    fireAt: DateTime(2026, 8, 12, 9),
    status: status,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReminderDto', () {
    test('round-trips a reminder', () {
      final original = _reminder('r1');
      final restored = ReminderDto.fromJson(ReminderDto(original).toJson());
      expect(restored, original);
    });

    test('drops corrupt records instead of crashing', () {
      expect(ReminderDto.fromJson({'id': 'x'}), isNull);
      expect(
        ReminderDto.fromJson({
          ...ReminderDto(_reminder('r1')).toJson(),
          'status': 'nonsense',
        }),
        isNull,
      );
    });
  });

  for (final (name, buildRepo)
      in <(String, Future<ReminderRepository> Function())>[
        (
          'InMemoryReminderRepository',
          () async => InMemoryReminderRepository(),
        ),
        (
          'SharedPreferencesReminderRepository',
          () async {
            SharedPreferences.setMockInitialValues({});
            return SharedPreferencesReminderRepository(
              await SharedPreferences.getInstance(),
            );
          },
        ),
      ]) {
    group(name, () {
      test('saves, updates, and deletes reminders', () async {
        final repo = await buildRepo();

        await repo.save(_reminder('r1'));
        await repo.save(_reminder('r2'));
        expect(await repo.loadAll(), hasLength(2));

        // Saving the same id updates in place.
        await repo.save(_reminder('r1', status: ReminderStatus.cancelled));
        final all = await repo.loadAll();
        expect(all, hasLength(2));
        expect(
          all.firstWhere((r) => r.id == 'r1').status,
          ReminderStatus.cancelled,
        );

        await repo.delete('r2');
        expect(await repo.loadAll(), hasLength(1));
      });
    });
  }
}
