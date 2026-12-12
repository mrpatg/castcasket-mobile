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
}
