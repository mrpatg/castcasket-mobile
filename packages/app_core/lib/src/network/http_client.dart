import 'package:dio/dio.dart';

import '../auth/auth_interceptor.dart';
import '../auth/token_store.dart';
import '../config/app_config.dart';

/// Builds the shared HTTP client. Add app-wide interceptors here.
Dio createHttpClient(
  AppConfig config, {
  TokenStore? tokenStore,
  bool logRequests = false,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'accept': 'application/json'},
      contentType: 'application/json',
    ),
  );
  if (tokenStore != null) dio.interceptors.add(AuthInterceptor(tokenStore));
  if (logRequests) {
    dio.interceptors.add(
      LogInterceptor(requestBody: false, responseBody: false),
    );
  }
  return dio;
}
