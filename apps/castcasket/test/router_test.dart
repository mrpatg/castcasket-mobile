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

    test('splash opens My picks when signed in', () {
      expect(go(signedIn, '/splash'), '/me/picks');
    });

    test('splash opens latest when signed out', () {
      expect(go(signedOut, '/splash'), '/');
    });

    test('signed-out users are sent to login from My picks', () {
      expect(go(signedOut, '/me/picks'), '/login');
    });

    test('signed-in users skip login and sign up', () {
      expect(go(signedIn, '/login'), '/me/picks');
      expect(go(signedIn, '/signup'), '/me/picks');
    });

    test('public pages are open to everyone', () {
      expect(go(signedOut, '/movie/238'), isNull);
      expect(go(signedIn, '/'), isNull);
    });
  });
}
