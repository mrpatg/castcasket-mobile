import 'package:app_core/app_core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DioException err(int status, [Object? data]) {
    final req = RequestOptions(path: '/x');
    return DioException(
      requestOptions: req,
      type: DioExceptionType.badResponse,
      response: Response(requestOptions: req, statusCode: status, data: data),
    );
  }

  test('uses the server {error} message when present', () {
    final e = ApiException.fromDio(err(400, {'error': 'Bad q'}));
    expect(e.message, 'Bad q');
    expect(e.statusCode, 400);
  });

  test('maps rate limiting', () {
    expect(ApiException.fromDio(err(429)).message, contains('Too many'));
  });

  test('AuthInterceptor sends the stored token as a bearer header', () async {
    final store = InMemoryTokenStore();
    await store.write('abc');
    final dio = Dio()..interceptors.add(AuthInterceptor(store));
    String? sent;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          sent = o.headers['authorization'] as String?;
          h.resolve(Response(requestOptions: o, statusCode: 200));
        },
      ),
    );
    await dio.get<void>('https://example.invalid/x');
    expect(sent, 'Bearer abc');
  });

  test('AppConfig.validate rejects a missing base URL', () {
    const c = AppConfig(env: 'dev', appName: 'x', apiBaseUrl: '');
    expect(c.validate, throwsStateError);
  });
}
