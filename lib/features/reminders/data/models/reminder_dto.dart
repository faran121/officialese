import '../../domain/entities/reminder.dart';

/// JSON (de)serialization for locally persisted reminders. Hand-written —
/// small, and it keeps the reminders feature free of codegen.
class ReminderDto {
  const ReminderDto(this.entity);

  final Reminder entity;

  static Reminder? fromJson(Map<String, dynamic> json) {
    final status = ReminderStatus.fromWireName(json['status'] as String? ?? '');
    final deadline = DateTime.tryParse(json['deadline'] as String? ?? '');
    final fireAt = DateTime.tryParse(json['fire_at'] as String? ?? '');
    final id = json['id'] as String?;
    final letterId = json['letter_id'] as String?;
    if (status == null ||
        deadline == null ||
        fireAt == null ||
        id == null ||
        letterId == null) {
      // A corrupt record is dropped rather than crashing reminder loading.
      return null;
    }
    return Reminder(
      id: id,
      letterId: letterId,
      issuingBody: json['issuing_body'] as String? ?? '',
      categoryWireName: json['category'] as String? ?? 'other',
      deadline: deadline,
      fireAt: fireAt,
      status: status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': entity.id,
      'letter_id': entity.letterId,
      'issuing_body': entity.issuingBody,
      'category': entity.categoryWireName,
      'deadline': entity.deadline.toIso8601String(),
      'fire_at': entity.fireAt.toIso8601String(),
      'status': entity.status.wireName,
    };
  }
}
