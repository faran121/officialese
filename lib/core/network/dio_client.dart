import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';

/// Supplies the current user's access token, or null when signed out.
/// Kept as a callback so this file stays free of Supabase imports and the
/// client is trivially testable.
typedef AccessTokenProvider = String? Function();

/// Builds the single configured [Dio] instance all remote data sources use.
/// Timeouts are always bounded; auth-token injection is centralized here.
Dio buildDioClient({required AccessTokenProvider accessTokenProvider}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiEndpoints.functionsBase,
      connectTimeout: AppConstants.requestTimeout,
      receiveTimeout: AppConstants.requestTimeout,
      sendTimeout: AppConstants.requestTimeout,
      headers: {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = accessTokenProvider();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );

  return dio;
}
