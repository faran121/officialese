import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../models/reminder_dto.dart';

/// In-memory implementation, the provider's own default (mock-first wiring).
class InMemoryReminderRepository implements ReminderRepository {
  final _reminders = <String, Reminder>{};

  @override
  Future<List<Reminder>> loadAll() async => _reminders.values.toList();

  @override
  Future<void> save(Reminder reminder) async =>
      _reminders[reminder.id] = reminder;

  @override
  Future<void> delete(String reminderId) async => _reminders.remove(reminderId);

  @override
  Future<void> deleteAll() async => _reminders.clear();
}

/// SharedPreferences-backed implementation, overridden in at app startup.
/// Reminders carry no sensitive letter content — issuing body and dates
/// only — so shared_preferences is an acceptable home for them.
class SharedPreferencesReminderRepository implements ReminderRepository {
  SharedPreferencesReminderRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'reminders.all';

  @override
  Future<List<Reminder>> loadAll() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw) as List;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ReminderDto.fromJson)
        .whereType<Reminder>()
        .toList();
  }

  @override
  Future<void> save(Reminder reminder) async {
    final all = await loadAll();
    final updated = [
      ...all.where((existing) => existing.id != reminder.id),
      reminder,
    ];
    await _write(updated);
  }

  @override
  Future<void> delete(String reminderId) async {
    final all = await loadAll();
    await _write(all.where((r) => r.id != reminderId).toList());
  }

  @override
  Future<void> deleteAll() async => _prefs.remove(_key);

  Future<void> _write(List<Reminder> reminders) async {
    await _prefs.setString(
      _key,
      jsonEncode([for (final r in reminders) ReminderDto(r).toJson()]),
    );
  }
}
