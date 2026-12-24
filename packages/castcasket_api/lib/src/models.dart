import 'filters.dart';
import 'json.dart';

export 'json.dart' show Json;

enum LifeStatus {
  alive,
  dead,
  unknown;

  static LifeStatus parse(Object? v) => switch (v) {
    'alive' => alive,
    'dead' => dead,
    _ => unknown,
  };
}

/// `alive | dead | mixed | unknown`, used to colour stats.
enum Tone {
  alive,
  dead,
  mixed,
  unknown;

  static Tone parse(Object? v) =>
      values.firstWhere((t) => t.name == v, orElse: () => unknown);
}

enum MediaKind {
  movie,
  tv,
  season,
  episode,
  person;

  static MediaKind parse(Object? v) =>
      values.firstWhere((k) => k.name == v, orElse: () => movie);
}

class Photo {
  const Photo({this.small, this.large});
  factory Photo.fromJson(Json j) =>
      Photo(small: asString(j['small']), large: asString(j['large']));
  final String? small;
  final String? large;
}

class SearchResult {
  const SearchResult({
    required this.kind,
    required this.id,
    required this.title,
    this.year,
    this.overview = '',
    this.poster,
    required this.path,
    this.genres = const [],
    this.tally,
  });
  factory SearchResult.fromJson(Json j) => SearchResult(
    kind: MediaKind.parse(j['kind']),
    id: asInt(j['id']) ?? 0,
    title: asString(j['title']) ?? '',
    year: asInt(j['year']),
    overview: asString(j['overview']) ?? '',
    poster: asString(j['poster']),
    path: asString(j['path']) ?? '',
    genres: asStrings(j['genres']),
    tally: j['tally'] is Map<String, dynamic>
        ? SearchTally.fromJson(j['tally'] as Json)
        : null,
  );
  final MediaKind kind;
  final int id;
  final String title;
  final int? year;
  final String overview;
  final String? poster;
  final String path;

  /// Genre slugs.
  final List<String> genres;

  /// The saved cast tally when the title was looked up before; else null.
  final SearchTally? tally;
}

/// Saved cast counts of a search result.
class SearchTally {
  const SearchTally({
    this.castTotal = 0,
    this.alive = 0,
    this.dead = 0,
    this.unknown = 0,
    this.percentDead,
  });
  factory SearchTally.fromJson(Json j) => SearchTally(
    castTotal: asInt(j['castTotal']) ?? 0,
    alive: asInt(j['alive']) ?? 0,
    dead: asInt(j['dead']) ?? 0,
    unknown: asInt(j['unknown']) ?? 0,
    percentDead: asInt(j['percentDead']),
  );
  final int castTotal;
  final int alive;
  final int dead;
  final int unknown;
  final int? percentDead;
}

class PersonResult {
  const PersonResult({
    required this.id,
    required this.name,
    this.photo,
    this.knownFor = const [],
    required this.path,
  });
  factory PersonResult.fromJson(Json j) => PersonResult(
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    photo: asString(j['photo']),
    knownFor: asStrings(j['knownFor']),
    path: asString(j['path']) ?? '',
  );
  final int id;
  final String name;
  final String? photo;
  final List<String> knownFor;
  final String path;
}

class SearchPage {
  const SearchPage({
    required this.query,
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.results,
    required this.people,
    this.nextPage,
    this.hasMore = false,
    this.hidden = 0,
    this.filters = TitleFilters.none,
    this.genres = const [],
  });
  factory SearchPage.fromJson(Json j) => SearchPage(
    query: asString(j['query']) ?? '',
    page: asInt(j['page']) ?? 1,
    totalPages: asInt(j['totalPages']) ?? 0,
    totalResults: asInt(j['totalResults']) ?? 0,
    results: asList(j['results'], SearchResult.fromJson),
    people: asList(j['people'], PersonResult.fromJson),
    nextPage: asInt(j['nextPage']),
    hasMore: asBool(j['hasMore']),
    hidden: asInt(j['hidden']) ?? 0,
    filters: j['filters'] is Map<String, dynamic>
        ? TitleFilters.fromJson(j['filters'] as Json)
        : TitleFilters.none,
    genres: asList(j['genres'], GenreCount.fromJson),
  );
  final String query;
  final int page;
  final int totalPages;
  final int totalResults;
  final List<SearchResult> results;
  final List<PersonResult> people;

  /// The TMDB page to ask for next; null at the end. A filtered search may
  /// read several pages at once, so this is not always `page + 1`.
  final int? nextPage;
  final bool hasMore;

  /// Movies and shows read but left out by the filters.
  final int hidden;
  final TitleFilters filters;

  /// Genres among what was read, for the genre picker.
  final List<GenreCount> genres;
}

class CastStats {
  const CastStats({
    required this.total,
    required this.alive,
    required this.dead,
    required this.unknown,
    this.percentDead,
    required this.verdict,
    required this.tone,
  });
  factory CastStats.fromJson(Json j) => CastStats(
    total: asInt(j['total']) ?? 0,
    alive: asInt(j['alive']) ?? 0,
    dead: asInt(j['dead']) ?? 0,
    unknown: asInt(j['unknown']) ?? 0,
    percentDead: asInt(j['percentDead']),
    verdict: asString(j['verdict']) ?? '',
    tone: Tone.parse(j['tone']),
  );
  final int total;
  final int alive;
  final int dead;
  final int unknown;
  final int? percentDead;
  final String verdict;
  final Tone tone;
}

class CastMember {
  const CastMember({
    required this.id,
    required this.name,
    required this.character,
    this.episodeCount,
    required this.order,
    this.guest = false,
    required this.status,
    this.born,
    this.died,
    this.age,
    this.ageApproximate = false,
    this.diedPrecision,
    this.photo,
  });
  factory CastMember.fromJson(Json j) => CastMember(
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    character: asString(j['character']) ?? '',
    episodeCount: asInt(j['episodeCount']),
    order: asInt(j['order']) ?? 0,
    guest: j['guest'] == true,
    status: LifeStatus.parse(j['status']),
    born: asString(j['born']),
    died: asString(j['died']),
    age: asInt(j['age']),
    ageApproximate: j['ageApproximate'] == true,
    diedPrecision: asString(j['diedPrecision']),
    photo: j['photo'] is Map<String, dynamic>
        ? Photo.fromJson(j['photo'] as Json)
        : null,
  );
  final int id;
  final String name;
  final String character;
  final int? episodeCount;
  final int order;
  final bool guest;
  final LifeStatus status;
  final String? born;
  final String? died;
  final int? age;

  /// A date is only known to the month or year, so [age] may be off by one.
  final bool ageApproximate;

  /// How exact [died] is: `day`, `month` or `year`.
  final String? diedPrecision;
  final Photo? photo;
}

/// A movie, show, season or episode with its cast.
class TitlePage {
  const TitlePage({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle,
    required this.path,
    this.overview = '',
    this.poster,
    this.backdrop,
    this.genres = const [],
    this.released,
    this.summary = '',
    required this.stats,
    this.cast = const [],
    this.castTotal = 0,
    this.checkedAt,
    this.warnings = const [],
    this.raw = const {},
  });
  factory TitlePage.fromJson(Json j) => TitlePage(
    kind: MediaKind.parse(j['kind']),
    id: asInt(j['id']) ?? 0,
    title: asString(j['title']) ?? '',
    subtitle: asString(j['subtitle']),
    path: asString(j['path']) ?? '',
    overview: asString(j['overview']) ?? '',
    poster: asString(j['poster']),
    backdrop: asString(j['backdrop']),
    genres: asStrings(j['genres']),
    released: asString(j['released']),
    summary: asString(j['summary']) ?? '',
    stats: CastStats.fromJson((j['stats'] as Json?) ?? const {}),
    cast: asList(j['cast'], CastMember.fromJson),
    castTotal: asInt(j['castTotal']) ?? 0,
    checkedAt: asDate(j['checkedAt']),
    warnings: asStrings(j['warnings']),
    raw: j,
  );
  final MediaKind kind;
  final int id;
  final String title;
  final String? subtitle;
  final String path;
  final String overview;
  final String? poster;
  final String? backdrop;
  final List<String> genres;
  final String? released;
  final String summary;
  final CastStats stats;
  final List<CastMember> cast;
  final int castTotal;
  final DateTime? checkedAt;

  /// Why some cast details are missing, e.g. Wikidata not answering. They
  /// fill in on later requests.
  final List<String> warnings;

  /// The full response, for fields not modelled yet (seasons, watch, etc.).
  final Json raw;
}

class PersonCredit {
  const PersonCredit({
    required this.kind,
    required this.id,
    required this.title,
    this.year,
    this.character = '',
    this.poster,
    required this.path,
    this.genres = const [],
  });
  factory PersonCredit.fromJson(Json j) => PersonCredit(
    kind: MediaKind.parse(j['kind']),
    id: asInt(j['id']) ?? 0,
    title: asString(j['title']) ?? '',
    year: asInt(j['year']),
    character: asString(j['character']) ?? '',
    poster: asString(j['poster']),
    path: asString(j['path']) ?? '',
    genres: asStrings(j['genres']),
  );
  final MediaKind kind;
  final int id;
  final String title;
  final int? year;
  final String character;
  final String? poster;
  final String path;

  /// Genre slugs.
  final List<String> genres;
}

/// A person's whole filmography, filtered and paged
/// (`GET /person/{id}/credits`).
class PersonCredits {
  const PersonCredits({
    required this.id,
    this.name = '',
    this.sort = CreditSort.popular,
    this.filters = TitleFilters.none,
    this.genres = const [],
    this.items = const [],
    this.paging = const PageInfo(),
  });
  factory PersonCredits.fromJson(Json j) => PersonCredits(
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    sort: CreditSort.parse(j['sort']),
    filters: j['filters'] is Map<String, dynamic>
        ? TitleFilters.fromJson(j['filters'] as Json)
        : TitleFilters.none,
    genres: asList(j['genres'], GenreCount.fromJson),
    items: asList(j['items'], PersonCredit.fromJson),
    paging: PageInfo.fromJson(j),
  );
  final int id;
  final String name;
  final CreditSort sort;
  final TitleFilters filters;

  /// Every genre in their credits (before filters), most first.
  final List<GenreCount> genres;
  final List<PersonCredit> items;
  final PageInfo paging;
}

class PersonPage {
  const PersonPage({
    required this.id,
    required this.name,
    required this.path,
    required this.status,
    this.born,
    this.died,
    this.age,
    this.ageApproximate = false,
    this.bornPrecision,
    this.diedPrecision,
    this.warnings = const [],
    this.photo,
    this.biography = '',
    this.knownFor = const [],
    this.recentCredits = const [],
    this.creditCount,
    this.genres = const [],
  });
  factory PersonPage.fromJson(Json j) => PersonPage(
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    path: asString(j['path']) ?? '',
    status: LifeStatus.parse(j['status']),
    born: asString(j['born']),
    died: asString(j['died']),
    age: asInt(j['age']),
    ageApproximate: j['ageApproximate'] == true,
    bornPrecision: asString(j['bornPrecision']),
    diedPrecision: asString(j['diedPrecision']),
    warnings: asStrings(j['warnings']),
    photo: j['photo'] is Map<String, dynamic>
        ? Photo.fromJson(j['photo'] as Json)
        : null,
    biography: asString(j['biography']) ?? '',
    knownFor: asList(j['knownFor'], PersonCredit.fromJson),
    recentCredits: asList(j['recentCredits'], PersonCredit.fromJson),
    creditCount: asInt(j['creditCount']),
    genres: asList(j['genres'], GenreCount.fromJson),
  );
  final int id;
  final String name;
  final String path;
  final LifeStatus status;
  final String? born;
  final String? died;
  final int? age;

  /// A date is only known to the month or year, so [age] may be off by one.
  final bool ageApproximate;

  /// How exact [born] and [died] are: `day`, `month` or `year`.
  final String? bornPrecision;
  final String? diedPrecision;

  /// Why some details are missing, e.g. Wikidata not answering.
  final List<String> warnings;
  final Photo? photo;
  final String biography;
  final List<PersonCredit> knownFor;
  final List<PersonCredit> recentCredits;

  /// Movies and shows they're credited in; null from servers that predate
  /// the full filmography endpoint.
  final int? creditCount;

  /// Every genre in their credits, most first.
  final List<GenreCount> genres;
}

/// Names accepted by `GET /api/v1/lists/{name}`.
enum ListName {
  recentLosses('recent-losses'),
  recentDeaths('recent-deaths'),
  mostGone('most-gone'),
  lastOneStanding('last-one-standing'),
  stillHere('still-here');

  const ListName(this.slug);
  final String slug;
}

/// A curated list. Items are either titles or deaths depending on the list.
class CuratedList {
  const CuratedList({
    required this.name,
    required this.heading,
    this.description = '',
    this.titles = const [],
    this.deaths = const [],
    this.filters = TitleFilters.none,
    this.genres = const [],
    this.paging = const PageInfo(),
  });
  factory CuratedList.fromJson(Json j) {
    final items = (j['items'] as List?) ?? const [];
    final maps = items.whereType<Map<String, dynamic>>();
    // Title items carry a `kind`; death items do not.
    return CuratedList(
      name: asString(j['name']) ?? '',
      heading: asString(j['heading']) ?? '',
      description: asString(j['description']) ?? '',
      titles: maps
          .where((m) => m.containsKey('kind'))
          .map(ListTitle.fromJson)
          .toList(),
      deaths: maps
          .where((m) => !m.containsKey('kind'))
          .map(ListDeath.fromJson)
          .toList(),
      filters: j['filters'] is Map<String, dynamic>
          ? TitleFilters.fromJson(j['filters'] as Json)
          : TitleFilters.none,
      genres: asList(j['genres'], GenreCount.fromJson),
      paging: PageInfo.fromJson(j),
    );
  }
  final String name;
  final String heading;
  final String description;
  final List<ListTitle> titles;
  final List<ListDeath> deaths;
  final TitleFilters filters;

  /// Genres among everything matching the other filters, most first.
  final List<GenreCount> genres;
  final PageInfo paging;

  /// Titles or deaths on this page.
  int get length => titles.length + deaths.length;
}

class ListTitle {
  const ListTitle({
    required this.kind,
    required this.id,
    required this.title,
    required this.path,
    this.year,
    this.endYear,
    this.poster,
    this.castTotal = 0,
    this.alive = 0,
    this.dead = 0,
    this.unknown = 0,
    this.percentDead,
    this.latestDeath,
    this.lastSurvivor,
    this.genres = const [],
  });
  factory ListTitle.fromJson(Json j) => ListTitle(
    kind: MediaKind.parse(j['kind']),
    id: asInt(j['id']) ?? 0,
    title: asString(j['title']) ?? '',
    path: asString(j['path']) ?? '',
    year: asInt(j['year']),
    endYear: asInt(j['endYear']),
    poster: asString(j['poster']),
    castTotal: asInt(j['castTotal']) ?? 0,
    alive: asInt(j['alive']) ?? 0,
    dead: asInt(j['dead']) ?? 0,
    unknown: asInt(j['unknown']) ?? 0,
    percentDead: asInt(j['percentDead']),
    latestDeath: j['latestDeath'] is Map
        ? PersonRef.fromJson(j['latestDeath'] as Json)
        : null,
    lastSurvivor: j['lastSurvivor'] is Map
        ? PersonRef.fromJson(j['lastSurvivor'] as Json)
        : null,
    genres: asStrings(j['genres']),
  );
  final MediaKind kind;
  final int id;
  final String title;
  final String path;
  final int? year;

  /// Last year a show aired; null for movies and shows still running.
  final int? endYear;
  final String? poster;
  final int castTotal;
  final int alive;
  final int dead;
  final int unknown;
  final int? percentDead;
  final PersonRef? latestDeath;
  final PersonRef? lastSurvivor;

  /// Genre slugs.
  final List<String> genres;
}

/// A person mentioned by a list item (`latestDeath`, `lastSurvivor`).
class PersonRef {
  const PersonRef({required this.id, required this.name, this.died});
  factory PersonRef.fromJson(Json j) => PersonRef(
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    died: asString(j['died']),
  );
  final int id;
  final String name;

  /// ISO date (`2026-12-05`), when known.
  final String? died;
}

class ListDeath {
  const ListDeath({
    required this.id,
    required this.name,
    required this.died,
    this.diedPrecision = 'day',
    this.age,
    this.photo,
    this.latest,
    this.movieCredits = 0,
    this.showCredits = 0,
    this.path,
  });
  factory ListDeath.fromJson(Json j) {
    final credits = j['credits'] is Map ? j['credits'] as Json : const {};
    return ListDeath(
      id: asInt(j['id']) ?? 0,
      name: asString(j['name']) ?? '',
      died: asString(j['died']) ?? '',
      diedPrecision: asString(j['diedPrecision']) ?? 'day',
      age: asInt(j['age']),
      photo: asString(j['photo']),
      latest: j['latest'] is Map
          ? DeathCredit.fromJson(j['latest'] as Json)
          : null,
      movieCredits: asInt(credits['movies']) ?? 0,
      showCredits: asInt(credits['shows']) ?? 0,
      path: asString(j['path']),
    );
  }
  final int id;
  final String name;

  /// ISO date; see [diedPrecision] (`day`, `month` or `year`).
  final String died;
  final String diedPrecision;
  final int? age;
  final String? photo;

  /// Their most recent movie or show.
  final DeathCredit? latest;

  /// How many movies and shows they are credited in, [latest] included.
  final int movieCredits;
  final int showCredits;

  /// Their person page, e.g. `/person/5-jane-doe`.
  final String? path;

  String? get latestTitle => latest?.title;
}

/// One credit of someone who died: the title and who they played.
class DeathCredit {
  const DeathCredit({
    required this.title,
    required this.path,
    this.character,
    this.kind = MediaKind.movie,
    this.year,
  });
  factory DeathCredit.fromJson(Json j) => DeathCredit(
    title: asString(j['title']) ?? '',
    path: asString(j['path']) ?? '',
    character: asString(j['character']),
    kind: MediaKind.parse(j['kind']),
    year: asInt(j['year']),
  );
  final String title;
  final String path;
  final String? character;
  final MediaKind kind;
  final int? year;

  /// Id parsed from [path] (`/tv/62650-chicago-med` gives 62650).
  int get id => int.tryParse(path.split('/').last.split('-').first) ?? 0;
}

/// Signed-in user (`AuthUser`).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.emailVerified = false,
    this.image,
  });
  factory AuthUser.fromJson(Json j) => AuthUser(
    id: asString(j['id']) ?? '',
    name: asString(j['name']) ?? '',
    email: asString(j['email']) ?? '',
    emailVerified: j['emailVerified'] == true,
    image: asString(j['image']),
  );
  final String id;
  final String name;
  final String email;
  final bool emailVerified;
  final String? image;
}

/// Result of sign-in / sign-up (`AuthResult`).
class AuthResult {
  const AuthResult({required this.token, required this.user});
  factory AuthResult.fromJson(Json j) => AuthResult(
    token: asString(j['token']) ?? '',
    user: AuthUser.fromJson((j['user'] as Json?) ?? const {}),
  );
  final String token;
  final AuthUser user;
}

/// One of your pick lists, as listed by `GET /me/picks`.
class PickListSummary {
  const PickListSummary({
    required this.id,
    required this.name,
    this.count = 0,
    this.updatedAt,
  });
  factory PickListSummary.fromJson(Json j) => PickListSummary(
    id: asString(j['id']) ?? '${j['id'] ?? ''}',
    name: asString(j['name']) ?? '',
    count: asInt(j['count']) ?? 0,
    updatedAt: asDate(j['updatedAt']),
  );
  final String id;
  final String name;
  final int count;
  final DateTime? updatedAt;
}

class PickPerson {
  const PickPerson({
    required this.id,
    required this.name,
    this.note,
    required this.status,
    this.age,
    this.died,
    this.ageApproximate = false,
    this.diedPrecision,
    this.photo,
  });
  factory PickPerson.fromJson(Json j) => PickPerson(
    id: asInt(j['id']) ?? 0,
    name: asString(j['name']) ?? '',
    note: asString(j['note']),
    status: LifeStatus.parse(j['status']),
    age: asInt(j['age']),
    died: asString(j['died']),
    ageApproximate: j['ageApproximate'] == true,
    diedPrecision: asString(j['diedPrecision']),
    photo: switch (j['photo']) {
      final Map<String, dynamic> m => Photo.fromJson(m),
      final String s => Photo(small: s, large: s),
      _ => null,
    },
  );
  final int id;
  final String name;
  final String? note;
  final LifeStatus status;
  final int? age;
  final String? died;

  /// A date is only known to the month or year, so [age] may be off by one.
  final bool ageApproximate;

  /// How exact [died] is: `day`, `month` or `year`.
  final String? diedPrecision;
  final Photo? photo;
}

/// A full pick list (`GET /picks/{id}`).
class PickList {
  const PickList({
    required this.id,
    required this.name,
    this.note,
    this.mine = false,
    this.shareUrl,
    this.headline,
    this.people = const [],
    this.stats,
  });
  factory PickList.fromJson(Json j) => PickList(
    id: asString(j['id']) ?? '${j['id'] ?? ''}',
    name: asString(j['name']) ?? '',
    note: asString(j['note']),
    mine: j['mine'] == true,
    shareUrl: asString(j['shareUrl']),
    headline: asString(j['headline']),
    people: asList(j['people'], PickPerson.fromJson),
    stats: j['stats'] is Map<String, dynamic>
        ? CastStats.fromJson(j['stats'] as Json)
        : null,
  );
  final String id;
  final String name;
  final String? note;
  final bool mine;
  final String? shareUrl;
  final String? headline;
  final List<PickPerson> people;
  final CastStats? stats;
}
