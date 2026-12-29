import 'json.dart';

/// Alive and dead in one part of your [Tally].
class TallyPart {
  const TallyPart({this.count = 0, this.alive = 0, this.dead = 0});

  /// People, titles or lists counted, whichever this part is about.
  final int count;
  final int alive;
  final int dead;
}

/// Your score, from `GET /me/stats`: how many of the people you follow, the
/// casts of the movies and shows you follow, and your picks are alive or dead.
class Tally {
  const Tally({
    this.alive = 0,
    this.dead = 0,
    this.percentDead,
    this.label = '',
    this.people = const TallyPart(),
    this.titles = const TallyPart(),
    this.titlesChecked = 0,
    this.picks = const TallyPart(),
  });

  /// Reads the whole `/me/stats` answer.
  factory Tally.fromStats(Json j) {
    Json map(Object? v) => v is Json ? v : const {};
    final t = map(j['tally']);
    final people = map(t['people']);
    final titles = map(t['titles']);
    final picks = map(t['picks']);
    TallyPart part(Json p, String count) => TallyPart(
      count: asInt(p[count]) ?? 0,
      alive: asInt(p['alive']) ?? 0,
      dead: asInt(p['dead']) ?? 0,
    );
    return Tally(
      alive: asInt(t['alive']) ?? 0,
      dead: asInt(t['dead']) ?? 0,
      percentDead: asInt(t['percentDead']),
      label: asString(t['label']) ?? '',
      people: part(people, 'count'),
      titles: part(titles, 'count'),
      titlesChecked: asInt(titles['checked']) ?? 0,
      picks: part(picks, 'lists'),
    );
  }

  final int alive;
  final int dead;

  /// 0 to 100, or null with nothing counted.
  final int? percentDead;

  /// A one-liner for the score, such as "Classic taste".
  final String label;

  /// People you follow.
  final TallyPart people;

  /// Casts of the movies and shows you follow.
  final TallyPart titles;

  /// How many of those titles have been counted so far.
  final int titlesChecked;

  /// Everyone in your pick lists.
  final TallyPart picks;

  bool get isEmpty => alive + dead == 0;
}
