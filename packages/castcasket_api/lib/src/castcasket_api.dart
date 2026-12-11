import 'package:dio/dio.dart';

import 'json.dart';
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

  // ---- Auth (Better Auth). The token is also returned in the
  // `set-auth-token` header, which app_core's AuthInterceptor stores.

  Future<Json> _post(String path, [Object? body]) async {
    final res = await _dio.post<Map<String, dynamic>>(path, data: body ?? {});
    return res.data ?? const {};
  }

  /// `POST /api/auth/sign-in/email`
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async => AuthResult.fromJson(
    await _post('/api/auth/sign-in/email', {
      'email': email,
      'password': password,
    }),
  );

  /// `POST /api/auth/sign-up/email` (password: 8+ characters).
  Future<AuthResult> signUp({
    required String name,
    required String email,
    required String password,
  }) async => AuthResult.fromJson(
    await _post('/api/auth/sign-up/email', {
      'name': name,
      'email': email,
      'password': password,
    }),
  );

  /// `POST /api/auth/sign-out`
  Future<void> signOut() async => _post('/api/auth/sign-out');

  /// `GET /api/auth/get-session`: the current user, or null when signed out.
  Future<AuthUser?> currentUser() async {
    final res = await _dio.get<dynamic>('/api/auth/get-session');
    final data = res.data;
    if (data is! Map<String, dynamic> || data['user'] is! Map) return null;
    return AuthUser.fromJson(data['user'] as Json);
  }

  // ---- Pick lists

  /// `GET /api/v1/me/picks` (auth).
  Future<List<PickListSummary>> myPicks() async {
    final j = await _get('/api/v1/me/picks');
    return asList(j['items'], PickListSummary.fromJson);
  }

  /// `GET /api/v1/picks/{id}` (public; `mine` is true for your own lists).
  Future<PickList> pickList(String id) async =>
      PickList.fromJson(await _get('/api/v1/picks/$id'));
}
