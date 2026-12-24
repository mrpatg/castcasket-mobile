import 'package:castcasket_api/castcasket_api.dart';

/// A "Try" example under the home page search; opens its page directly.
class HomeExample {
  const HomeExample(this.kind, this.id, this.title);

  final MediaKind kind;
  final int id;
  final String title;
}

// The pools and the hourly pick are copied from the website
// (src/config/examples.ts in mrpatg/cast-casket), so the app and the site
// show the same examples at the same time. The API doesn't serve them.
const _classics = [
  HomeExample(MediaKind.movie, 238, 'The Godfather'),
  HomeExample(MediaKind.movie, 289, 'Casablanca'),
  HomeExample(MediaKind.movie, 630, 'The Wizard of Oz'),
  HomeExample(MediaKind.movie, 578, 'Jaws'),
  HomeExample(MediaKind.movie, 105, 'Back to the Future'),
  HomeExample(MediaKind.movie, 11, 'Star Wars'),
  HomeExample(MediaKind.movie, 2108, 'The Breakfast Club'),
  HomeExample(MediaKind.movie, 621, 'Grease'),
  HomeExample(MediaKind.movie, 1366, 'Rocky'),
  HomeExample(MediaKind.movie, 1585, "It's a Wonderful Life"),
  HomeExample(MediaKind.movie, 85, 'Raiders of the Lost Ark'),
  HomeExample(MediaKind.movie, 15121, 'The Sound of Music'),
  HomeExample(MediaKind.movie, 239, 'Some Like It Hot'),
  HomeExample(MediaKind.movie, 872, "Singin' in the Rain"),
  HomeExample(MediaKind.movie, 601, 'E.T. the Extra-Terrestrial'),
  HomeExample(MediaKind.movie, 620, 'Ghostbusters'),
  HomeExample(MediaKind.movie, 13, 'Forrest Gump'),
  HomeExample(MediaKind.movie, 680, 'Pulp Fiction'),
  HomeExample(MediaKind.tv, 141, 'Cheers'),
  HomeExample(MediaKind.tv, 1678, 'The Golden Girls'),
  HomeExample(MediaKind.tv, 918, 'M*A*S*H'),
  HomeExample(MediaKind.tv, 253, 'Star Trek'),
  HomeExample(MediaKind.tv, 1400, 'Seinfeld'),
  HomeExample(MediaKind.tv, 1668, 'Friends'),
  HomeExample(MediaKind.tv, 1920, 'Twin Peaks'),
  HomeExample(MediaKind.tv, 3452, 'Frasier'),
  HomeExample(MediaKind.tv, 4087, 'The X-Files'),
  HomeExample(MediaKind.tv, 456, 'The Simpsons'),
];

const _recent = [
  HomeExample(MediaKind.movie, 872585, 'Oppenheimer'),
  HomeExample(MediaKind.movie, 346698, 'Barbie'),
  HomeExample(MediaKind.movie, 693134, 'Dune: Part Two'),
  HomeExample(MediaKind.movie, 361743, 'Top Gun: Maverick'),
  HomeExample(MediaKind.movie, 545611, 'Everything Everywhere All at Once'),
  HomeExample(MediaKind.movie, 402431, 'Wicked'),
  HomeExample(MediaKind.movie, 1022789, 'Inside Out 2'),
  HomeExample(MediaKind.movie, 1233413, 'Sinners'),
  HomeExample(MediaKind.tv, 100088, 'The Last of Us'),
  HomeExample(MediaKind.tv, 136315, 'The Bear'),
  HomeExample(MediaKind.tv, 95396, 'Severance'),
  HomeExample(MediaKind.tv, 126308, 'Shōgun'),
  HomeExample(MediaKind.tv, 76331, 'Succession'),
  HomeExample(MediaKind.tv, 119051, 'Wednesday'),
  HomeExample(MediaKind.tv, 66732, 'Stranger Things'),
  HomeExample(MediaKind.tv, 111803, 'The White Lotus'),
  HomeExample(MediaKind.tv, 125935, 'Abbott Elementary'),
  HomeExample(MediaKind.tv, 107113, 'Only Murders in the Building'),
];

const _mask = 0xFFFFFFFF;

/// The site's seeded shuffle (mulberry32), in 32-bit arithmetic.
List<HomeExample> _shuffled(List<HomeExample> items, int seed) {
  var s = seed & _mask;
  double rand() {
    s = (s + 0x6d2b79f5) & _mask;
    var t = ((s ^ (s >> 15)) * (s | 1)) & _mask;
    t = (t ^ (t + (t ^ (t >> 7)) * (t | 61))) & _mask;
    return (t ^ (t >> 14)) / 4294967296;
  }

  final out = [...items];
  for (var i = out.length - 1; i > 0; i--) {
    final j = (rand() * (i + 1)).floor();
    final swapped = out[i];
    out[i] = out[j];
    out[j] = swapped;
  }
  return out;
}

/// One movie and one show from a pool, so every set mixes both.
List<HomeExample> _pair(List<HomeExample> pool, int seed) {
  final order = _shuffled(pool, seed);
  return [
    order.firstWhere((e) => e.kind == MediaKind.movie),
    order.firstWhere((e) => e.kind == MediaKind.tv),
  ];
}

/// Four examples for the hour of [now]: classic, new, classic, new.
List<HomeExample> homeExamples(DateTime now) {
  final hour = now.millisecondsSinceEpoch ~/ Duration.millisecondsPerHour;
  var old = _pair(_classics, hour * 2 + 1);
  var fresh = _pair(_recent, hour * 2 + 2);
  // Alternate which comes first so the movie isn't always in front.
  if (hour.isOdd) {
    old = old.reversed.toList();
  } else {
    fresh = fresh.reversed.toList();
  }
  return [old[0], fresh[0], old[1], fresh[1]];
}
