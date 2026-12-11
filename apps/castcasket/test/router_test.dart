import 'package:castcasket/src/router.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('routeFor maps kinds to app routes', () {
    expect(routeFor(MediaKind.movie, 238), '/movie/238');
    expect(routeFor(MediaKind.season, 5), '/tv/5');
    expect(routeFor(MediaKind.person, 3084), '/person/3084');
  });
}
