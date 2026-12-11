import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridden in main() with the build-time config.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider must be overridden'),
);

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final httpClientProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  return createHttpClient(
    config,
    tokenStore: ref.watch(tokenStoreProvider),
    logRequests: config.isDev,
  );
});

final apiProvider = Provider<CastCasketApi>(
  (ref) => CastCasketApi(ref.watch(httpClientProvider)),
);

/// Runs [call] and converts network errors to [ApiException].
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}
