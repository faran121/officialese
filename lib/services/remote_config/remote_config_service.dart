/// Hides the remote config SDK from the rest of the app. Every getter falls
/// back to the caller-supplied default on any failure — remote config must
/// never block or crash a feature; it only tunes it.
abstract interface class RemoteConfigService {
  Future<void> initialize();

  int getInt(String key, {required int defaultValue});
}

/// Remote config keys used by the app, defined once so a typo can't diverge
/// between the read site and the dashboard.
abstract final class RemoteConfigKeys {
  /// Overrides [AppConstants.freeMonthlyScanLimit] without an app release —
  /// e.g. widening it for a promotional period.
  static const freeMonthlyScanLimit = 'free_monthly_scan_limit';
}

/// Default implementation (mock-first wiring): returns the caller's default
/// unless a value has been injected for tests. main.dart overrides to
/// [FirebaseRemoteConfigService] once Firebase is configured.
class MockRemoteConfigService implements RemoteConfigService {
  MockRemoteConfigService({this._overrides = const {}});

  final Map<String, int> _overrides;

  @override
  Future<void> initialize() async {}

  @override
  int getInt(String key, {required int defaultValue}) =>
      _overrides[key] ?? defaultValue;
}
