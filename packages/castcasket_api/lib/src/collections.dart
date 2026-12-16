import 'filters.dart';
import 'json.dart';
import 'models.dart';

/// `draft | scheduled | live | ended | archived`. The public API only
/// returns live, ended and archived.
enum CollectionState {
  draft,
  scheduled,
  live,
  ended,
  archived;

  static CollectionState parse(Object? v) =>
      values.firstWhere((s) => s.name == v, orElse: () => live);
}

/// `live` (default) or `archive`, for `GET /collections?view=`.
enum CollectionView { live, archive }

class CollectionCounts {
  const CollectionCounts({
    this.people = 0,
    this.movies = 0,
    this.shows = 0,
    this.total = 0,
  });
  factory CollectionCounts.fromJson(Json j) => CollectionCounts(
    people: asInt(j['people']) ?? 0,
    movies: asInt(j['movies']) ?? 0,
    shows: asInt(j['shows']) ?? 0,
    total: asInt(j['total']) ?? 0,
  );
  final int people;
  final int movies;
  final int shows;
  final int total;
}

/// A special collection as listed by `GET /collections`.
class CollectionSummary {
  const CollectionSummary({
    required this.slug,
    required this.name,
    this.description,
    required this.path,
    this.state = CollectionState.live,
    this.featured = false,
    this.startsAt,
    this.endsAt,
    this.counts = const CollectionCounts(),
    this.images = const [],
  });
  factory CollectionSummary.fromJson(Json j) => CollectionSummary(
    slug: asString(j['slug']) ?? '',
    name: asString(j['name']) ?? '',
    description: asString(j['description']),
    path: asString(j['path']) ?? '',
    state: CollectionState.parse(j['state']),
    featured: asBool(j['featured']),
    startsAt: asDate(j['startsAt']),
    endsAt: asDate(j['endsAt']),
    counts: CollectionCounts.fromJson(
      j['counts'] is Map<String, dynamic> ? j['counts'] as Json : const {},
    ),
    images: asStrings(j['images']),
  );
  final String slug;
  final String name;
  final String? description;
  final String path;
  final CollectionState state;

  /// Pinned to the home page while live.
  final bool featured;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final CollectionCounts counts;

  /// Up to four photos and posters, for a card.
  final List<String> images;
}

/// One page of `GET /collections`.
class CollectionPage {
  const CollectionPage({
    this.view = CollectionView.live,
    this.items = const [],
    this.paging = const PageInfo(),
  });
  factory CollectionPage.fromJson(Json j) => CollectionPage(
    view: j['view'] == 'archive' ? CollectionView.archive : CollectionView.live,
    items: asList(j['items'], CollectionSummary.fromJson),
    paging: PageInfo.fromJson(j),
  );
  final CollectionView view;
  final List<CollectionSummary> items;
  final PageInfo paging;
}

/// A movie or show in a collection.
class CollectionTitle {
  const CollectionTitle({
    required this.kind,
    required this.id,
    required this.name,
    required this.path,
    this.year,
    this.poster,
    this.note,
    this.position = 0,
    this.tally,
  });
  factory CollectionTitle.fromJson(Json j) => CollectionTitle(
    kind: MediaKind.parse(j['kind']),
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    path: asString(j['path']) ?? '',
    year: asInt(j['year']),
    poster: asString(j['poster']),
    note: asString(j['note']),
    position: asInt(j['position']) ?? 0,
    tally: j['tally'] is Map<String, dynamic>
        ? ListTitle.fromJson(j['tally'] as Json)
        : null,
  );
  final MediaKind kind;
  final int id;
  final String name;
  final String path;
  final int? year;
  final String? poster;
  final String? note;

  /// Place in the whole collection (people and titles share one order).
  final int position;

  /// The saved cast tally; null until the title has been looked up.
  final ListTitle? tally;
}

/// One collection (`GET /collections/{slug}`).
class Collection extends CollectionSummary {
  const Collection({
    required super.slug,
    required super.name,
    super.description,
    required super.path,
    super.state,
    super.featured,
    super.startsAt,
    super.endsAt,
    super.counts,
    super.images,
    this.people = const [],
    this.titles = const [],
    this.stats,
    this.headline = '',
  });
  factory Collection.fromJson(Json j) {
    final s = CollectionSummary.fromJson(j);
    return Collection(
      slug: s.slug,
      name: s.name,
      description: s.description,
      path: s.path,
      state: s.state,
      featured: s.featured,
      startsAt: s.startsAt,
      endsAt: s.endsAt,
      counts: s.counts,
      images: s.images,
      people: asList(j['people'], PickPerson.fromJson),
      titles: asList(j['titles'], CollectionTitle.fromJson),
      stats: j['stats'] is Map<String, dynamic>
          ? CastStats.fromJson(j['stats'] as Json)
          : null,
      headline: asString(j['headline']) ?? '',
    );
  }

  /// People, in collection order.
  final List<PickPerson> people;

  /// Movies and shows, in collection order.
  final List<CollectionTitle> titles;

  /// Alive/dead across [people].
  final CastStats? stats;

  /// e.g. "14 of 20 still alive".
  final String headline;
}
