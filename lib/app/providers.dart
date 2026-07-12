import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/dio_client.dart';
import '../core/network/network_info.dart';
import '../features/settings/data/repositories/settings_repository_impl.dart';
import '../features/settings/domain/repositories/settings_repository.dart';

/// Base providers, wired mock-first: every provider backed by a real external
/// dependency defaults to a mock/fake implementation, and main.dart overrides
/// it to the real one in exactly one place. The whole test suite therefore
/// runs deterministically offline with zero per-test override boilerplate.

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => InMemorySettingsRepository(),
);

final networkInfoProvider = Provider<NetworkInfo>(
  (ref) => const AlwaysOnlineNetworkInfo(),
);

/// Supplies the signed-in user's access token to the Dio auth interceptor.
/// Defaults to signed-out; overridden in main.dart once Supabase auth exists.
final accessTokenProvider = Provider<AccessTokenProvider>(
  (ref) =>
      () => null,
);

final dioProvider = Provider<Dio>(
  (ref) => buildDioClient(accessTokenProvider: ref.watch(accessTokenProvider)),
);
