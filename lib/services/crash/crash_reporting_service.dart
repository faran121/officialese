/// Hides the crash reporting SDK from the rest of the app. Recording a
/// crash must itself never crash the app — every implementation swallows
/// its own failures.
abstract interface class CrashReportingService {
  Future<void> initialize();

  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  });

  Future<void> log(String message);
}

/// Default implementation (mock-first wiring): records in memory. main.dart
/// overrides to [FirebaseCrashReportingService] once Firebase is configured.
class MockCrashReportingService implements CrashReportingService {
  final recordedErrors = <(Object error, StackTrace stackTrace, bool fatal)>[];
  final logs = <String>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) async {
    recordedErrors.add((error, stackTrace, fatal));
  }

  @override
  Future<void> log(String message) async {
    logs.add(message);
  }
}
