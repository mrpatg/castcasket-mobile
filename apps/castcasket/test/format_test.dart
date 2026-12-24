import 'package:castcasket/src/format.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_test/flutter_test.dart';

ListDeath _death(MediaKind latestKind, int movies, int shows) => ListDeath(
  id: 1,
  name: 'A',
  died: '2026-12-05',
  latest: DeathCredit(title: 'T', path: '/x/1', kind: latestKind),
  movieCredits: movies,
  showCredits: shows,
);

void main() {
  test('formatDate writes dates like the site', () {
    expect(formatDate('2026-12-05'), 'Dec 5, 2026');
    expect(formatDate('2026-12-05', precision: 'month'), 'Dec 2026');
    expect(formatDate('2026-12-05', precision: 'year'), '2026');
    expect(formatDate('soon'), 'soon');
  });

  test('kindAndYears', () {
    expect(kindAndYears(MediaKind.movie, 2005, null), 'Movie · 2005');
    expect(kindAndYears(MediaKind.tv, 2015, null), 'TV · 2015–now');
    expect(kindAndYears(MediaKind.tv, 2002, 2008), 'TV · 2002–2008');
    expect(kindAndYears(MediaKind.tv, null, null), 'TV');
  });

  test('moreCredits matches the site wording', () {
    expect(
      moreCredits(_death(MediaKind.tv, 1, 5)),
      ' and 5 more (1 movie, 4 shows)',
    );
    expect(moreCredits(_death(MediaKind.tv, 0, 4)), ' and 3 more shows');
    expect(
      moreCredits(_death(MediaKind.movie, 7, 1)),
      ' and 7 more (6 movies, 1 show)',
    );
    expect(moreCredits(_death(MediaKind.tv, 0, 1)), '');
    expect(moreCredits(_death(MediaKind.movie, 2, 0)), ' and 1 more movie');
  });

  test('dates are never shown as more exact than the record', () {
    expect(formatSavedDate('1976-01-01'), '1976');
    expect(formatSavedDate('2026-12-22'), 'Dec 22, 2026');

    // As the live API answers for Henri Delannoy (/person/11644).
    final yearOnly = PersonPage.fromJson({
      'status': 'dead',
      'born': '1873-10-14',
      'bornPrecision': 'day',
      'died': '1976-01-01',
      'diedPrecision': 'year',
      'age': 102,
      'ageApproximate': true,
    });
    expect(lifeLine(yearOnly), 'Died 1976 at about 102 · born Oct 14, 1873');
    expect(
      lifeLine(PersonPage.fromJson({'status': 'dead', 'died': null})),
      'Died (date unknown)',
    );
  });

  test('lifeLine for the living and the unknown', () {
    expect(
      lifeLine(
        PersonPage.fromJson({
          'status': 'alive',
          'born': '1950-01-01',
          'bornPrecision': 'year',
          'age': 76,
          'ageApproximate': true,
        }),
      ),
      'Age about 76 · born 1950',
    );
    expect(
      lifeLine(PersonPage.fromJson({'status': 'unknown'})),
      'No birth or death record found',
    );
    expect(
      lifeLine(
        PersonPage.fromJson({'status': 'unknown', 'born': '1890-05-02'}),
      ),
      'Born May 2, 1890, no death record',
    );
  });

  test('pickLine and castLine', () {
    final dead = {
      'status': 'dead',
      'died': '1931-03-01',
      'diedPrecision': 'month',
      'age': 37,
      'ageApproximate': true,
    };
    expect(pickLine(PickPerson.fromJson(dead)), 'Died Mar 1931 at about 37');
    expect(castLine(CastMember.fromJson(dead)), 'Died Mar 1931 at about 37');
    final alive = {'status': 'alive', 'age': 45};
    expect(pickLine(PickPerson.fromJson(alive)), 'Age 45');
    expect(castLine(CastMember.fromJson(alive)), 'Age 45');
    expect(castLine(CastMember.fromJson({'status': 'unknown'})), isNull);
  });
}
