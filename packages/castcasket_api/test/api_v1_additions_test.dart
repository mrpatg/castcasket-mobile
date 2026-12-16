import 'dart:convert';
import 'dart:typed_data';

import 'package:castcasket_api/castcasket_api.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

/// Answers every request with [body] and remembers the last request.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body);

  final Object body;
  RequestOptions? last;
  Object? lastBody;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    lastBody = options.data;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(CastCasketApi, _FakeAdapter) _api(Object body) {
  final adapter = _FakeAdapter(body);
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter;
  return (CastCasketApi(dio), adapter);
}

void main() {
  group('filters and paging', () {
    test('TitleFilters sends only what is set', () {
      const f = TitleFilters(genre: 'drama', kind: TitleKind.tv, deadMin: 50);
      expect(f.toQuery(), {'genre': 'drama', 'kind': 'tv', 'deadMin': 50});
      expect(TitleFilters.none.toQuery(), isEmpty);
      expect(f.extraCount, 1);
      expect(f.copyWith(genre: () => null).genre, isNull);
      expect(f.copyWith(genre: () => null).kind, TitleKind.tv);
      expect(
        f ==
            const TitleFilters(genre: 'drama', kind: TitleKind.tv, deadMin: 50),
        isTrue,
      );
    });

    test('CuratedList reads paging, filters and genre counts', () {
      final l = CuratedList.fromJson({
        'name': 'most-gone',
        'heading': 'Most of the cast gone',
        'short': 'Most gone',
        'description': '',
        'filters': {
          'genre': 'western',
          'kind': null,
          'deadMin': null,
          'deadMax': null,
          'yearMin': 1950,
          'yearMax': null,
        },
        'genres': [
          {'slug': 'western', 'name': 'Western', 'count': 12},
        ],
        'page': 2,
        'limit': 30,
        'total': 75,
        'totalPages': 3,
        'hasMore': true,
        'items': [
          {
            'kind': 'movie',
            'id': 1,
            'title': 'A',
            'path': '/movie/1-a',
            'genres': ['western'],
          },
        ],
      });
      expect(l.paging.page, 2);
      expect(l.paging.hasMore, isTrue);
      expect(l.paging.total, 75);
      expect(l.filters.genre, 'western');
      expect(l.filters.yearMin, 1950);
      expect(l.genres.single.count, 12);
      expect(l.titles.single.genres, ['western']);
    });

    test('an older server without paging fields means one page', () {
      final l = CuratedList.fromJson({
        'name': 'recent-deaths',
        'items': [
          {'id': 5, 'name': 'Jane', 'died': '2026-12-01'},
        ],
      });
      expect(l.paging.hasMore, isFalse);
      expect(l.filters.isEmpty, isTrue);
      expect(l.genres, isEmpty);
      expect(l.deaths.single.path, isNull);
    });

    test('ListDeath reads its person path', () {
      final d = ListDeath.fromJson({
        'id': 5,
        'name': 'Jane Doe',
        'died': '2026-12-01',
        'path': '/person/5-jane-doe',
      });
      expect(d.path, '/person/5-jane-doe');
    });

    test('SearchPage reads nextPage, tally and genres', () {
      final p = SearchPage.fromJson({
        'query': 'star',
        'page': 1,
        'totalPages': 40,
        'totalResults': 800,
        'nextPage': 4,
        'scannedPages': 3,
        'hasMore': true,
        'filters': {'genre': 'science-fiction'},
        'hidden': 22,
        'genres': [
          {'slug': 'science-fiction', 'name': 'Science fiction', 'count': 8},
        ],
        'results': [
          {
            'kind': 'movie',
            'id': 11,
            'title': 'Star Wars',
            'path': '/movie/11-star-wars',
            'genres': ['science-fiction'],
            'tally': {
              'castTotal': 50,
              'alive': 30,
              'dead': 15,
              'unknown': 5,
              'percentDead': 33,
              'checkedAt': '2026-12-01T00:00:00Z',
            },
          },
          {
            'kind': 'tv',
            'id': 12,
            'title': 'Star Trek',
            'path': '/tv/12',
            'genres': [],
            'tally': null,
          },
        ],
        'people': [],
      });
      expect(p.nextPage, 4);
      expect(p.hasMore, isTrue);
      expect(p.hidden, 22);
      expect(p.filters.genre, 'science-fiction');
      expect(p.results.first.tally?.dead, 15);
      expect(p.results.first.tally?.percentDead, 33);
      expect(p.results.last.tally, isNull);
    });

    test('PersonPage reads creditCount and genres', () {
      final p = PersonPage.fromJson({
        'id': 1,
        'name': 'A',
        'status': 'alive',
        'creditCount': 87,
        'genres': [
          {'slug': 'drama', 'name': 'Drama', 'count': 40},
        ],
      });
      expect(p.creditCount, 87);
      expect(p.genres.single.slug, 'drama');
      expect(PersonPage.fromJson({'id': 1}).creditCount, isNull);
    });

    test('PersonCredits reads items, sort and paging', () {
      final c = PersonCredits.fromJson({
        'id': 1,
        'name': 'A',
        'path': '/person/1-a',
        'sort': 'newest',
        'filters': {'kind': 'movie'},
        'genres': [
          {'slug': 'drama', 'name': 'Drama', 'count': 40},
        ],
        'items': [
          {
            'kind': 'movie',
            'id': 2,
            'title': 'B',
            'year': 2001,
            'character': 'C',
            'poster': null,
            'path': '/movie/2-b',
            'date': '2001-05-01',
            'genres': ['drama'],
          },
        ],
        'page': 1,
        'limit': 24,
        'total': 40,
        'totalPages': 2,
        'hasMore': true,
      });
      expect(c.sort, CreditSort.newest);
      expect(c.filters.kind, TitleKind.movie);
      expect(c.items.single.genres, ['drama']);
      expect(c.paging.totalPages, 2);
    });
  });

  group('collections', () {
    test('CollectionPage and Collection parse', () {
      final page = CollectionPage.fromJson({
        'view': 'live',
        'items': [
          {
            'slug': 'holiday-classics',
            'name': 'Holiday classics',
            'description': null,
            'path': '/collections/holiday-classics',
            'url': 'https://castcasket.com/collections/holiday-classics',
            'state': 'live',
            'featured': true,
            'startsAt': null,
            'endsAt': '2027-01-02T00:00:00Z',
            'counts': {'people': 2, 'movies': 3, 'shows': 0, 'total': 5},
            'images': ['https://img/1.jpg'],
            'updatedAt': '2026-12-14T00:00:00Z',
          },
        ],
        'page': 1,
        'limit': 24,
        'total': 1,
        'totalPages': 1,
        'hasMore': false,
      });
      final s = page.items.single;
      expect(s.featured, isTrue);
      expect(s.counts.movies, 3);
      expect(s.endsAt, DateTime.utc(2027, 1, 2));

      final c = Collection.fromJson({
        'slug': 'holiday-classics',
        'name': 'Holiday classics',
        'state': 'ended',
        'people': [
          {'id': 1, 'name': 'A', 'status': 'dead', 'note': 'Santa'},
        ],
        'titles': [
          {
            'kind': 'movie',
            'id': 9,
            'name': 'Elf',
            'path': '/movie/9-elf',
            'year': 2003,
            'poster': null,
            'note': null,
            'position': 1,
            'tally': {
              'kind': 'movie',
              'id': 9,
              'title': 'Elf',
              'path': '/movie/9-elf',
              'alive': 20,
              'dead': 2,
            },
          },
        ],
        'stats': {'alive': 0, 'dead': 1, 'verdict': 'All gone'},
        'headline': '0 of 1 still alive',
      });
      expect(c.state, CollectionState.ended);
      expect(c.people.single.note, 'Santa');
      expect(c.titles.single.tally?.dead, 2);
      expect(c.headline, '0 of 1 still alive');
    });
  });

  group('requests', () {
    test('list sends page, limit and filters', () async {
      final (api, fake) = _api({'items': []});
      await api.list(
        ListName.mostGone,
        page: 3,
        filters: const TitleFilters(kind: TitleKind.movie, yearMax: 1980),
      );
      expect(fake.last!.path, '/api/v1/lists/most-gone');
      expect(fake.last!.queryParameters, {
        'page': 3,
        'limit': 30,
        'kind': 'movie',
        'yearMax': 1980,
      });
    });

    test('search sends filters and the page to read from', () async {
      final (api, fake) = _api({'results': [], 'people': []});
      await api.search(
        'star',
        page: 4,
        filters: const TitleFilters(genre: 'drama'),
      );
      expect(fake.last!.queryParameters, {
        'q': 'star',
        'page': 4,
        'genre': 'drama',
      });
    });

    test('personCredits drops filters the endpoint does not take', () async {
      final (api, fake) = _api({'items': []});
      await api.personCredits(
        7,
        filters: const TitleFilters(genre: 'drama', deadMin: 10),
        sort: CreditSort.oldest,
        page: 2,
      );
      expect(fake.last!.path, '/api/v1/person/7/credits');
      expect(fake.last!.queryParameters, {
        'genre': 'drama',
        'sort': 'oldest',
        'page': 2,
        'limit': 24,
      });
    });

    test('collections and genres', () async {
      var (api, fake) = _api({'items': []});
      await api.collections(view: CollectionView.archive);
      expect(fake.last!.queryParameters['view'], 'archive');

      (api, fake) = _api({
        'items': [
          {
            'slug': 'drama',
            'name': 'Drama',
            'movie': [18],
            'tv': [18],
          },
        ],
      });
      final g = await api.genres();
      expect(g.single.name, 'Drama');
    });

    test('reportMistake posts JSON and skips an empty note', () async {
      final (api, fake) = _api({'ok': true, 'id': 3, 'count': 2});
      final r = await api.reportMistake(
        kind: ReportKind.person,
        id: 9201,
        problem: ReportProblem.status,
        note: '  ',
      );
      expect(fake.last!.method, 'POST');
      expect(fake.last!.path, '/api/v1/reports');
      expect(fake.lastBody, {
        'kind': 'person',
        'id': 9201,
        'problem': 'status',
      });
      expect(r.count, 2);
    });
  });
}
