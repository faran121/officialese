enum ReminderStatus {
  scheduled('scheduled'),
  sent('sent'),
  cancelled('cancelled'),
  dismissed('dismissed');

  const ReminderStatus(this.wireName);

  final String wireName;

  static ReminderStatus? fromWireName(String value) {
    for (final status in values) {
      if (status.wireName == value) return status;
    }
    return null;
  }
}

/// A scheduled local notification for a letter's deadline. Carries enough
/// display information to render the Reminders screen on its own, since the
/// analyzed letter itself may no longer be in the session.
class Reminder {
  const Reminder({
    required this.id,
    required this.letterId,
    required this.issuingBody,
    required this.categoryWireName,
    required this.deadline,
    required this.fireAt,
    required this.status,
  });

  final String id;
  final String letterId;
  final String issuingBody;
  final String categoryWireName;
  final DateTime deadline;
  final DateTime fireAt;
  final ReminderStatus status;

  bool get isUpcoming =>
      status == ReminderStatus.scheduled && deadline.isAfter(DateTime.now());

  Reminder copyWith({ReminderStatus? status}) {
    return Reminder(
      id: id,
      letterId: letterId,
      issuingBody: issuingBody,
      categoryWireName: categoryWireName,
      deadline: deadline,
      fireAt: fireAt,
      status: status ?? this.status,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.letterId == letterId &&
      other.issuingBody == issuingBody &&
      other.categoryWireName == categoryWireName &&
      other.deadline == deadline &&
      other.fireAt == fireAt &&
      other.status == status;

  @override
  int get hashCode => Object.hash(
    id,
    letterId,
    issuingBody,
    categoryWireName,
    deadline,
    fireAt,
    status,
  );
}
