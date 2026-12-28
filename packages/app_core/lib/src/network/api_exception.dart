import 'package:dio/dio.dart';

/// A single error type for the UI to handle, whatever went wrong underneath.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code, this.cause});

  /// Maps a [DioException] to a readable error. Understands the common
  /// `{"error": "..."}` body shape, and keeps a `code` if there is one.
  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    final serverMessage = data is Map && data['error'] is String
        ? data['error'] as String
        : null;
    final message =
        serverMessage ??
        switch (e.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.receiveTimeout ||
          DioExceptionType.sendTimeout => 'The request timed out.',
          DioExceptionType.connectionError => 'No connection to the server.',
          _ when status == 401 => 'Please sign in again.',
          _ when status == 404 => 'Not found.',
          _ when status == 429 => 'Too many requests. Try again in a minute.',
          _ when status != null && status >= 500 => 'The server had a problem.',
          _ => 'Something went wrong.',
        };
    return ApiException(
      message,
      statusCode: status,
      code: data is Map && data['code'] is String
          ? data['code'] as String
          : null,
      cause: e,
    );
  }

  final String message;
  final int? statusCode;

  /// The server's machine-readable error code (Better Auth sends one).
  final String? code;
  final Object? cause;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
