import 'package:castcasket_api/castcasket_api.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `2026-12-05` → `Dec 5, 2026`, as the site writes dates. [precision] is
/// the API's `diedPrecision`: `month` drops the day, `year` keeps the year.
/// Anything unparseable comes back as given.
String formatDate(String iso, {String precision = 'day'}) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  final month = _months[d.month - 1];
  return switch (precision) {
    'year' => '${d.year}',
    'month' => '$month ${d.year}',
    _ => '$month ${d.day}, ${d.year}',
  };
}

/// A saved date sent without a precision (`latestDeath` in lists): year-only
/// dates are saved as January 1, so that day shows as the year.
String formatSavedDate(String iso) =>
    formatDate(iso, precision: iso.endsWith('-01-01') ? 'year' : 'day');

/// When someone died, for a line under their name: `Died Jul 1, 2004 at 80`,
/// `Died 1976 at about 102`, or `Died (date unknown)`.
String diedLine({
  String? died,
  String? precision,
  int? age,
  bool approximate = false,
}) => [
  'Died',
  if (died == null)
    '(date unknown)'
  else
    formatDate(died, precision: precision ?? 'day'),
  if (age != null) 'at ${_age(age, approximate)}',
].join(' ');

/// The status line of a person page, worded like the site's.
String lifeLine(PersonPage p) {
  final born = p.born == null
      ? null
      : formatDate(p.born!, precision: p.bornPrecision ?? 'day');
  switch (p.status) {
    case LifeStatus.dead:
      final died = diedLine(
        died: p.died,
        precision: p.diedPrecision,
        age: p.age,
        approximate: p.ageApproximate,
      );
      return born == null ? died : '$died · born $born';
    case LifeStatus.alive:
      return [
        if (p.age != null) 'Age ${_age(p.age!, p.ageApproximate)}',
        if (born != null) 'born $born',
      ].join(' · ');
    case LifeStatus.unknown:
      return born == null
          ? 'No birth or death record found'
          : 'Born $born, no death record';
  }
}

/// The dates part of a pick list or collection row; null when there is
/// nothing to say.
String? pickLine(PickPerson p) {
  if (p.status == LifeStatus.dead) {
    return diedLine(
      died: p.died,
      precision: p.diedPrecision,
      age: p.age,
      approximate: p.ageApproximate,
    );
  }
  return p.age == null ? null : 'Age ${_age(p.age!, p.ageApproximate)}';
}

/// The dates part of a cast row; null when there is nothing to say.
String? castLine(CastMember c) {
  if (c.status == LifeStatus.dead) {
    return diedLine(
      died: c.died,
      precision: c.diedPrecision,
      age: c.age,
      approximate: c.ageApproximate,
    );
  }
  return c.age == null ? null : 'Age ${_age(c.age!, c.ageApproximate)}';
}

String _age(int age, bool approximate) => approximate ? 'about $age' : '$age';

/// `Movie · 2005`, `TV · 2015–now`, `TV · 2002–2008`.
String kindAndYears(MediaKind kind, int? year, int? endYear) {
  final isTv = kind != MediaKind.movie;
  final label = isTv ? 'TV' : 'Movie';
  if (year == null) return label;
  if (!isTv) return '$label · $year';
  if (endYear == null) return '$label · $year–now';
  if (endYear == year) return '$label · $year';
  return '$label · $year–$endYear';
}

/// The tail after someone's latest role: ` and 5 more (1 movie, 4 shows)`,
/// ` and 3 more shows`, or empty when the latest role is their only one.
String moreCredits(ListDeath d) {
  var movies = d.movieCredits;
  var shows = d.showCredits;
  if (d.latest != null) {
    if (d.latest!.kind == MediaKind.movie) {
      movies--;
    } else {
      shows--;
    }
  }
  if (movies < 0) movies = 0;
  if (shows < 0) shows = 0;
  final total = movies + shows;
  if (total == 0) return '';
  String n(int count, String word) => '$count $word${count == 1 ? '' : 's'}';
  if (shows == 0) return ' and ${n(movies, 'more movie')}';
  if (movies == 0) return ' and ${n(shows, 'more show')}';
  return ' and $total more (${n(movies, 'movie')}, ${n(shows, 'show')})';
}

/// "12,345", or "12k" when [short].
String formatCount(int n, {bool short = false}) {
  if (short && n >= 10000) return '${(n / 1000).round()}k';
  return '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
}
