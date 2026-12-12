import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'features/about/about_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/session.dart';
import 'features/home/home_screen.dart';
import 'features/lists/list_screen.dart';
import 'features/lists/lists.dart';
import 'features/person/person_screen.dart';
import 'features/picks/my_picks_screen.dart';
import 'features/picks/pick_list_screen.dart';
import 'features/search/search_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/title/title_screen.dart';

/// Routes mirror the website's paths (/movie/{id}, /tv/{id}, /person/{id},
/// /picks/{id}) so deep links from castcasket.com can be wired up later.
final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever the session changes.
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) => appRedirect(
      session: ref.read(sessionProvider),
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/signup',
        builder: (_, _) => const LoginScreen(startOnSignUp: true),
      ),
      GoRoute(
        path: '/search',
        builder: (_, s) =>
            SearchScreen(initialQuery: s.uri.queryParameters['q'] ?? ''),
      ),
      GoRoute(
        path: '/lists/:name',
        builder: (_, s) {
          final name = ListNameLabel.fromSlug(s.pathParameters['name'] ?? '');
          return name == null ? const HomeScreen() : ListScreen(name: name);
        },
      ),
      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
      GoRoute(path: '/me/picks', builder: (_, _) => const MyPicksScreen()),
      GoRoute(
        path: '/picks/:id',
        builder: (_, s) => PickListScreen(id: s.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/movie/:id',
        builder: (_, s) =>
            TitleScreen(kind: MediaKind.movie, id: _id(s.pathParameters)),
      ),
      GoRoute(
        path: '/tv/:id',
        builder: (_, s) =>
            TitleScreen(kind: MediaKind.tv, id: _id(s.pathParameters)),
      ),
      GoRoute(
        path: '/person/:id',
        builder: (_, s) => PersonScreen(id: _id(s.pathParameters)),
      ),
    ],
  );
});

/// Start-up and auth routing, kept pure so it can be unit tested.
///
/// - While the session loads, stay on the splash screen.
/// - After that, leave the splash: signed in → My picks, else → home.
/// - Signed-in users don't see login; signed-out users can't see My picks.
String? appRedirect({
  required AsyncValue<AuthUser?> session,
  required String location,
}) {
  if (session.isLoading && !session.hasValue) {
    return location == '/splash' ? null : '/splash';
  }
  final signedIn = session.value != null;
  final home = signedIn ? '/me/picks' : '/';
  if (location == '/splash') return home;
  if (signedIn && (location == '/login' || location == '/signup')) return home;
  if (!signedIn && location == '/me/picks') return '/login';
  return null;
}

/// Accepts "238" or the site's slugged form "238-the-godfather".
int _id(Map<String, String> params) =>
    int.tryParse((params['id'] ?? '').split('-').first) ?? 0;

/// Turns an API kind + id into an app route.
String routeFor(MediaKind kind, int id) => switch (kind) {
  MediaKind.person => '/person/$id',
  MediaKind.tv || MediaKind.season || MediaKind.episode => '/tv/$id',
  MediaKind.movie => '/movie/$id',
};
