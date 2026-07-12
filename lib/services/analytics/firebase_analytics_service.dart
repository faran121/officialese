import 'package:firebase_analytics/firebase_analytics.dart';

import 'analytics_service.dart';

class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    // Never let an analytics failure surface to the caller — a dropped
    // event is invisible; a crash from a dropped event would not be.
    try {
      await _analytics.logEvent(name: name, parameters: parameters);
    } catch (_) {
      // Swallowed by design; see class doc.
    }
  }
}
