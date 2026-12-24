import 'package:castcasket/src/features/home/examples.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('homeExamples picks what the website picks for the same hour', () {
    // From running the site's own homeExamples() (src/config/examples.ts).
    const site = {
      0: 'movie:13 tv:95396 tv:253 movie:872585',
      1: 'tv:1668 movie:1233413 movie:1585 tv:66732',
      2: 'movie:15121 tv:66732 tv:4087 movie:545611',
      495000: 'movie:872 tv:66732 tv:253 movie:346698',
      495001: 'tv:3452 movie:1022789 movie:289 tv:125935',
      503127: 'tv:3452 movie:872585 movie:85 tv:119051',
    };
    for (final MapEntry(key: hour, value: want) in site.entries) {
      final now = DateTime.fromMillisecondsSinceEpoch(
        hour * Duration.millisecondsPerHour,
      );
      expect(
        homeExamples(now).map((e) => '${e.kind.name}:${e.id}').join(' '),
        want,
      );
    }
  });
}
