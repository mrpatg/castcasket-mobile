import 'package:castcasket_api/castcasket_api.dart';
import 'package:test/test.dart';

void main() {
  test('SearchPage parses results and people', () {
    final page = SearchPage.fromJson({
      'query': 'godfather',
      'page': 1,
      'totalPages': 1,
      'totalResults': 2,
      'results': [
        {
          'kind': 'movie',
          'id': 238,
          'title': 'The Godfather',
          'year': 1972,
          'overview': '',
          'poster': null,
          'path': '/movie/238-the-godfather',
        },
      ],
      'people': [
        {
          'id': 3084,
          'name': 'Marlon Brando',
          'photo': null,
          'knownFor': ['The Godfather'],
          'path': '/person/3084-marlon-brando',
        },
      ],
    });
    expect(page.results.single.kind, MediaKind.movie);
    expect(page.results.single.year, 1972);
    expect(page.people.single.knownFor, ['The Godfather']);
  });

  test('TitlePage tolerates missing and unknown fields', () {
    final t = TitlePage.fromJson({
      'kind': 'tv',
      'id': 1,
      'title': 'Show',
      'path': '/tv/1-show',
      'someNewField': 42,
      'stats': {'total': 3, 'alive': 2, 'dead': 1, 'tone': 'mixed'},
      'cast': [
        {
          'id': 9,
          'name': 'A',
          'status': 'dead',
          'photo': {'small': 'x'},
        },
      ],
    });
    expect(t.kind, MediaKind.tv);
    expect(t.stats.tone, Tone.mixed);
    expect(t.cast.single.status, LifeStatus.dead);
    expect(t.cast.single.photo?.small, 'x');
    expect(t.raw['someNewField'], 42);
  });

  test('CuratedList splits titles and deaths', () {
    final l = CuratedList.fromJson({
      'name': 'recent-deaths',
      'heading': 'Recent deaths',
      'items': [
        {'id': 1, 'name': 'A', 'died': '2026-12-01'},
        {'kind': 'movie', 'id': 2, 'title': 'B', 'path': '/movie/2-b'},
      ],
    });
    expect(l.deaths.single.name, 'A');
    expect(l.titles.single.title, 'B');
  });

  test('AuthResult parses token and user', () {
    final r = AuthResult.fromJson({
      'token': 't0k',
      'user': {'id': 'u1', 'name': 'Pat', 'email': 'p@x.com'},
    });
    expect(r.token, 't0k');
    expect(r.user.email, 'p@x.com');
  });

  test('PickList parses people and accepts numeric ids', () {
    final l = PickList.fromJson({
      'id': 7,
      'name': 'My dead pool',
      'mine': true,
      'people': [
        {'id': 1, 'name': 'A', 'status': 'alive', 'photo': 'https://x/a.jpg'},
        {
          'id': 2,
          'name': 'B',
          'status': 'dead',
          'photo': {'small': 's', 'large': 'l'},
        },
      ],
      'stats': {'alive': 1, 'dead': 1, 'verdict': 'Half gone'},
    });
    expect(l.id, '7');
    expect(l.people.first.photo?.small, 'https://x/a.jpg');
    expect(l.people.last.status, LifeStatus.dead);
    expect(l.stats?.verdict, 'Half gone');
  });
}
