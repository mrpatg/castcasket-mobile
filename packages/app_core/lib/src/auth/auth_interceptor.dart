import 'package:dio/dio.dart';

import 'token_store.dart';

/// Sends `Authorization: Bearer <token>` when a token is stored, and saves a
/// new token whenever the server returns one in [tokenHeader] (Better Auth
/// uses `set-auth-token`). Clears the token on 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._store, {this.tokenHeader = 'set-auth-token'});

  final TokenStore _store;
  final String tokenHeader;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _store.read();
    if (token != null && token.isNotEmpty) {
      options.headers['authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final token = response.headers.value(tokenHeader);
    if (token != null && token.isNotEmpty) await _store.write(token);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) await _store.clear();
    handler.next(err);
  }
}
