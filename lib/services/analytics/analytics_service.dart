/// Hides the analytics SDK from the rest of the app. A failure here must
/// never affect the feature it's instrumenting — callers fire-and-forget.
abstract interface class AnalyticsService {
  Future<void> logEvent(String name, {Map<String, Object>? parameters});
}

/// Default implementation (mock-first wiring): records events in memory so
/// tests can assert on what was logged without a Firebase project. main.dart
/// overrides to [FirebaseAnalyticsService] once Firebase is configured.
class MockAnalyticsService implements AnalyticsService {
  final logged = <(String name, Map<String, Object>? parameters)>[];

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    logged.add((name, parameters));
  }
}
