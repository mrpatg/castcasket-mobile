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
