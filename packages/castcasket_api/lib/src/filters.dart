import 'json.dart';

/// A genre you can filter by (`GET /api/v1/genres`).
class Genre {
  const Genre({required this.slug, required this.name});
  factory Genre.fromJson(Json j) =>
      Genre(slug: asString(j['slug']) ?? '', name: asString(j['name']) ?? '');
  final String slug;
  final String name;
}

/// A genre and how many items have it, for a genre picker. Responses list
/// only genres that have results, so a picker built from them never offers
/// an empty choice.
class GenreCount {
  const GenreCount({required this.slug, required this.name, this.count = 0});
  factory GenreCount.fromJson(Json j) => GenreCount(
    slug: asString(j['slug']) ?? '',
    name: asString(j['name']) ?? '',
    count: asInt(j['count']) ?? 0,
  );
  final String slug;
  final String name;
  final int count;
}

/// Only movies or only shows.
enum TitleKind {
  movie,
  tv;

  static TitleKind? parse(Object? v) => switch (v) {
    'movie' => movie,
    'tv' => tv,
    _ => null,
  };
}

/// The title filters shared by lists, search and person credits.
///
/// Sent as query parameters; the API echoes back what it applied in
/// `filters` (null means not filtered).
class TitleFilters {
  const TitleFilters({
    this.genre,
    this.kind,
    this.yearMin,
    this.yearMax,
    this.deadMin,
    this.deadMax,
  });

  factory TitleFilters.fromJson(Json j) => TitleFilters(
    genre: asString(j['genre']),
    kind: TitleKind.parse(j['kind']),
    yearMin: asInt(j['yearMin']),
    yearMax: asInt(j['yearMax']),
    deadMin: asInt(j['deadMin']),
    deadMax: asInt(j['deadMax']),
  );

  static const none = TitleFilters();

  final String? genre;
  final TitleKind? kind;
  final int? yearMin;
  final int? yearMax;

  /// Share of the cast dead, 0–100.
  final int? deadMin;
  final int? deadMax;

  bool get isEmpty =>
      genre == null &&
      kind == null &&
      yearMin == null &&
      yearMax == null &&
      deadMin == null &&
      deadMax == null;

  /// How many of the "more filters" (years, share dead) are set.
  int get extraCount =>
      [yearMin, yearMax, deadMin, deadMax].where((v) => v != null).length;

  Map<String, dynamic> toQuery() => {
    'genre': ?genre,
    'kind': ?kind?.name,
    'yearMin': ?yearMin,
    'yearMax': ?yearMax,
    'deadMin': ?deadMin,
    'deadMax': ?deadMax,
  };

  /// Copy with some filters changed. Pass a function returning null to
  /// clear one, e.g. `copyWith(genre: () => null)`.
  TitleFilters copyWith({
    String? Function()? genre,
    TitleKind? Function()? kind,
    int? Function()? yearMin,
    int? Function()? yearMax,
    int? Function()? deadMin,
    int? Function()? deadMax,
  }) => TitleFilters(
    genre: genre == null ? this.genre : genre(),
    kind: kind == null ? this.kind : kind(),
    yearMin: yearMin == null ? this.yearMin : yearMin(),
    yearMax: yearMax == null ? this.yearMax : yearMax(),
    deadMin: deadMin == null ? this.deadMin : deadMin(),
    deadMax: deadMax == null ? this.deadMax : deadMax(),
  );

  @override
  bool operator ==(Object other) =>
      other is TitleFilters &&
      other.genre == genre &&
      other.kind == kind &&
      other.yearMin == yearMin &&
      other.yearMax == yearMax &&
      other.deadMin == deadMin &&
      other.deadMax == deadMax;

  @override
  int get hashCode =>
      Object.hash(genre, kind, yearMin, yearMax, deadMin, deadMax);
}

/// Order of a person's filmography.
enum CreditSort {
  popular,
  newest,
  oldest;

  static CreditSort parse(Object? v) =>
      values.firstWhere((s) => s.name == v, orElse: () => popular);
}

/// Paging fields shared by lists, collections and person credits. Older
/// servers send none of them; then there is one page.
class PageInfo {
  const PageInfo({
    this.page = 1,
    this.limit = 0,
    this.total = 0,
    this.totalPages = 1,
    this.hasMore = false,
  });
  factory PageInfo.fromJson(Json j) => PageInfo(
    page: asInt(j['page']) ?? 1,
    limit: asInt(j['limit']) ?? 0,
    total: asInt(j['total']) ?? 0,
    totalPages: asInt(j['totalPages']) ?? 1,
    hasMore: asBool(j['hasMore']),
  );
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasMore;
}
