/// Local notification scheduling behind an interface so nothing outside the
/// service layer touches the plugin. Failures must degrade gracefully — a
/// notification that can't be scheduled never crashes the app.
abstract interface class NotificationService {
  Future<void> initialize();

  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime fireAt,
  });

  Future<void> cancel(int id);
}

/// Recorded call for assertions in tests.
typedef ScheduledNotification = ({
  int id,
  String title,
  String body,
  DateTime fireAt,
});

/// Default implementation (mock-first wiring): records calls in memory so
/// the whole suite runs without the plugin. main.dart overrides to
/// [LocalNotificationService] on a real device.
class MockNotificationService implements NotificationService {
  final scheduled = <ScheduledNotification>[];
  final cancelledIds = <int>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime fireAt,
  }) async {
    scheduled.add((id: id, title: title, body: body, fireAt: fireAt));
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }
}
