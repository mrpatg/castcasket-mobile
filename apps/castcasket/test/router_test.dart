import 'package:castcasket/src/router.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const user = AuthUser(id: 'u1', name: 'Pat', email: 'p@example.com');
  const loading = AsyncLoading<AuthUser?>();
  const signedOut = AsyncData<AuthUser?>(null);
  const signedIn = AsyncData<AuthUser?>(user);

  test('routeFor maps kinds to app routes', () {
    expect(routeFor(MediaKind.movie, 238), '/movie/238');
    expect(routeFor(MediaKind.season, 5), '/tv/5');
    expect(routeFor(MediaKind.person, 3084), '/person/3084');
  });

  group('appRedirect', () {
    String? go(AsyncValue<AuthUser?> s, String loc) =>
        appRedirect(session: s, location: loc);

    test('stays on splash while the session loads', () {
      expect(go(loading, '/splash'), isNull);
      expect(go(loading, '/'), '/splash');
    });

    test('splash opens Home whether signed in or not', () {
      expect(go(signedIn, '/splash'), '/');
      expect(go(signedOut, '/splash'), '/');
    });

    test('old links map onto tabs', () {
      expect(go(signedOut, '/login'), '/account');
      expect(go(signedOut, '/signup'), '/account?mode=signup');
      expect(go(signedIn, '/me/picks'), '/picks');
    });

    test('tab and detail pages pass through', () {
      expect(go(signedOut, '/browse/movie/238'), isNull);
      expect(go(signedIn, '/picks'), isNull);
    });
  });

  test('tabPrefix keeps detail pages inside the current tab', () {
    expect(tabPrefix('/browse'), '/browse');
    expect(tabPrefix('/search/person/2'), '/search');
    expect(tabPrefix('/'), '');
    expect(tabPrefix('/movie/238'), '');
    expect(tabPrefix('/picks/pick/7'), '/picks');
  });
}
