import 'package:dio/dio.dart';

import 'models.dart';

/// Endpoints of the CastCasket v1 API. Pass in a configured [Dio] (base URL,
/// auth interceptor) so this class stays free of app concerns.
///
/// Errors surface as [DioException]; map them with `ApiException.fromDio`
/// in the app layer.
class CastCasketApi {
  CastCasketApi(this._dio);

  final Dio _dio;

  Future<Json> _get(String path, [Map<String, dynamic>? query]) async {
    final res = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: query,
    );
    return res.data ?? const {};
  }

  /// `GET /api/v1/search`: movies, shows and people.
  Future<SearchPage> search(String q, {int page = 1}) async =>
      SearchPage.fromJson(await _get('/api/v1/search', {'q': q, 'page': page}));

  /// `GET /api/v1/movie/{id}`
  Future<TitlePage> movie(int id, {String? region}) async =>
      TitlePage.fromJson(await _get('/api/v1/movie/$id', {'region': ?region}));

  /// `GET /api/v1/tv/{id}`
  Future<TitlePage> tv(int id) async =>
      TitlePage.fromJson(await _get('/api/v1/tv/$id'));

  /// `GET /api/v1/tv/{id}/season/{season}` (season 0 is Specials).
  Future<TitlePage> season(int id, int season) async =>
      TitlePage.fromJson(await _get('/api/v1/tv/$id/season/$season'));

  /// `GET /api/v1/person/{id}`
  Future<PersonPage> person(int id) async =>
      PersonPage.fromJson(await _get('/api/v1/person/$id'));

  /// `GET /api/v1/lists/{name}`
  Future<CuratedList> list(ListName name, {int limit = 30}) async =>
      CuratedList.fromJson(
        await _get('/api/v1/lists/${name.slug}', {'limit': limit}),
      );
}
