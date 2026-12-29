import 'package:dio/dio.dart';

import 'collections.dart';
import 'filters.dart';
import 'json.dart';
import 'models.dart';
import 'reports.dart';
import 'tally.dart';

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
  ///
  /// For the next page pass the last response's [SearchPage.nextPage]: a
  /// filtered search can read several TMDB pages in one call.
  Future<SearchPage> search(
    String q, {
    int page = 1,
    TitleFilters filters = TitleFilters.none,
  }) async => SearchPage.fromJson(
    await _get('/api/v1/search', {'q': q, 'page': page, ...filters.toQuery()}),
  );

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

  /// `GET /api/v1/person/{id}/credits`: the whole filmography. Only the
  /// genre, kind and year filters apply.
  Future<PersonCredits> personCredits(
    int id, {
    TitleFilters filters = TitleFilters.none,
    CreditSort sort = CreditSort.popular,
    int page = 1,
    int limit = 24,
  }) async => PersonCredits.fromJson(
    await _get('/api/v1/person/$id/credits', {
      'genre': ?filters.genre,
      'kind': ?filters.kind?.name,
      'yearMin': ?filters.yearMin,
      'yearMax': ?filters.yearMax,
      'sort': sort.name,
      'page': page,
      'limit': limit,
    }),
  );

  /// `GET /api/v1/lists/{name}`. `recent-deaths` only takes the genre and
  /// kind filters.
  Future<CuratedList> list(
    ListName name, {
    int page = 1,
    int limit = 30,
    TitleFilters filters = TitleFilters.none,
  }) async => CuratedList.fromJson(
    await _get('/api/v1/lists/${name.slug}', {
      'page': page,
      'limit': limit,
      ...filters.toQuery(),
    }),
  );

  /// `GET /api/v1/genres`: every genre you can filter by.
  Future<List<Genre>> genres() async =>
      asList((await _get('/api/v1/genres'))['items'], Genre.fromJson);

  /// `GET /api/v1/collections`: live collections (featured first) or the
  /// archive.
  Future<CollectionPage> collections({
    CollectionView view = CollectionView.live,
    int page = 1,
    int limit = 24,
  }) async => CollectionPage.fromJson(
    await _get('/api/v1/collections', {
      'view': view.name,
      'page': page,
      'limit': limit,
    }),
  );

  /// `GET /api/v1/collections/{slug}`
  Future<Collection> collection(String slug) async => Collection.fromJson(
    await _get('/api/v1/collections/${Uri.encodeComponent(slug)}'),
  );

  /// `POST /api/v1/reports`: report a mistake. No account needed; 5 a
  /// minute per IP.
  Future<ReportResult> reportMistake({
    required ReportKind kind,
    required int id,
    required ReportProblem problem,
    String? note,
  }) async {
    final trimmed = note?.trim();
    return ReportResult.fromJson(
      await _post('/api/v1/reports', {
        'kind': kind.name,
        'id': id,
        'problem': problem.name,
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      }),
    );
  }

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

  /// `POST /api/auth/sign-in/social` with a Google ID token from the phone's
  /// account picker. Creates the account on first use. An ID token skips the
  /// browser redirect the website uses.
  Future<AuthResult> signInWithGoogle(String idToken) async =>
      AuthResult.fromJson(
        await _post('/api/auth/sign-in/social', {
          'provider': 'google',
          'idToken': {'token': idToken},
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

  /// `GET /api/v1/me/stats` (auth): your alive/dead score.
  Future<Tally> myTally() async =>
      Tally.fromStats(await _get('/api/v1/me/stats'));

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
