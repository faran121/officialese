import 'package:firebase_remote_config/firebase_remote_config.dart';

import 'remote_config_service.dart';

class FirebaseRemoteConfigService implements RemoteConfigService {
  FirebaseRemoteConfigService({FirebaseRemoteConfig? remoteConfig})
    : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  final FirebaseRemoteConfig _remoteConfig;

  @override
  Future<void> initialize() async {
    try {
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      await _remoteConfig.fetchAndActivate();
    } catch (_) {
      // A failed fetch just means every getInt() falls back to its default
      // below — never blocks app startup.
    }
  }

  @override
  int getInt(String key, {required int defaultValue}) {
    try {
      final value = _remoteConfig.getInt(key);
      return value == 0 ? defaultValue : value;
    } catch (_) {
      return defaultValue;
    }
  }
}
