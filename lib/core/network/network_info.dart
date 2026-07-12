import 'package:connectivity_plus/connectivity_plus.dart';

/// Abstraction over connectivity so repositories and the UI can respect
/// offline state without depending on the plugin directly.
abstract interface class NetworkInfo {
  Future<bool> get isConnected;

  /// Live connectivity changes, current value first — so a widget that
  /// starts watching after the last change still sees the current state
  /// immediately instead of waiting for the next transition.
  Stream<bool> get onConnectivityChanged;
}

class ConnectivityNetworkInfo implements NetworkInfo {
  ConnectivityNetworkInfo(this._connectivity);

  final Connectivity _connectivity;

  @override
  Future<bool> get isConnected async =>
      _hasConnection(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get onConnectivityChanged async* {
    yield await isConnected;
    yield* _connectivity.onConnectivityChanged.map(_hasConnection);
  }

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);
}

/// Default used by provider wiring and tests: always online, deterministic.
class AlwaysOnlineNetworkInfo implements NetworkInfo {
  const AlwaysOnlineNetworkInfo();

  @override
  Future<bool> get isConnected async => true;

  @override
  Stream<bool> get onConnectivityChanged => Stream.value(true);
}
