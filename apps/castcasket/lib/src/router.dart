import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'features/about/about_screen.dart';
import 'features/account/account_screen.dart';
import 'features/auth/session.dart';
import 'features/browse/browse_screen.dart';
import 'features/collections/collections.dart';
import 'features/home/home_screen.dart';
import 'features/lists/list_screen.dart';
import 'features/lists/lists.dart';
import 'features/person/person_screen.dart';
import 'features/picks/my_picks_screen.dart';
import 'features/picks/pick_list_screen.dart';
import 'features/search/search_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/title/title_screen.dart';
import 'shell/app_shell.dart';

/// Tab roots, in bottom-bar order. Home is "/" so website paths like
/// /movie/238 open straight into the Home tab.
const tabRoots = ['/browse', '/search', '/', '/picks', '/account'];

/// Detail pages, available under every tab so the bottom bar stays visible:
/// /browse/movie/1, /search/person/2, /movie/1 (Home), /lists/most-gone ...
List<RouteBase> _detailRoutes() => [
  GoRoute(
    path: 'movie/:id',
    builder: (_, s) =>
        TitleScreen(kind: MediaKind.movie, id: _id(s.pathParameters)),
  ),
  GoRoute(
    path: 'tv/:id',
    builder: (_, s) =>
        TitleScreen(kind: MediaKind.tv, id: _id(s.pathParameters)),
  ),
  GoRoute(
    path: 'person/:id',
    builder: (_, s) => PersonScreen(id: _id(s.pathParameters)),
  ),
  GoRoute(
    path: 'pick/:id',
    builder: (_, s) => PickListScreen(id: s.pathParameters['id'] ?? ''),
  ),
  GoRoute(
    path: 'lists/:name',
    builder: (_, s) {
      final name = ListNameLabel.fromSlug(s.pathParameters['name'] ?? '');
      return name == null ? const HomeScreen() : ListScreen(name: name);
    },
  ),
  GoRoute(
    path: 'collections',
    builder: (_, _) => const CollectionsScreen(),
    routes: [
      GoRoute(
        path: ':slug',
        builder: (_, s) =>
            CollectionScreen(slug: s.pathParameters['slug'] ?? ''),
      ),
    ],
  ),
  GoRoute(path: 'about', builder: (_, _) => const AboutScreen()),
];

StatefulShellBranch _branch(String root, Widget Function(GoRouterState) page) =>
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: root,
          builder: (_, s) => page(s),
          routes: _detailRoutes(),
        ),
      ],
    );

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
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          _branch('/browse', (_) => const BrowseScreen()),
          _branch('/search', (s) {
            final q = s.uri.queryParameters['q'] ?? '';
            // Keyed on the query so /search?q=... from Home starts fresh.
            return SearchScreen(key: ValueKey(q), initialQuery: q);
          }),
          _branch('/', (_) => const HomeScreen()),
          _branch('/picks', (_) => const MyPicksScreen()),
          _branch(
            '/account',
            (s) => AccountScreen(
              startOnSignUp: s.uri.queryParameters['mode'] == 'signup',
            ),
          ),
        ],
      ),
    ],
  );
});

/// Start-up routing, kept pure so it can be unit tested.
///
/// - While the session loads, stay on the splash screen.
/// - Then open Home (which shows your picks first when signed in).
/// - Old /login, /signup and /me/picks links map onto the tabs.
String? appRedirect({
  required AsyncValue<AuthUser?> session,
  required String location,
}) {
  if (session.isLoading && !session.hasValue) {
    return location == '/splash' ? null : '/splash';
  }
  return switch (location) {
    '/splash' => '/',
    '/login' => '/account',
    '/signup' => '/account?mode=signup',
    '/me/picks' => '/picks',
    _ => null,
  };
}

/// The tab prefix of [location]: "/browse" for "/browse/movie/1", "" for Home.
String tabPrefix(String location) {
  final segments = Uri.parse(location).pathSegments;
  if (segments.isEmpty) return '';
  final root = '/${segments.first}';
  return tabRoots.contains(root) && root != '/' ? root : '';
}

extension DetailNavigation on BuildContext {
  /// Pushes a detail page (e.g. "/movie/238") inside the current tab, so the
  /// bottom bar stays and Back returns to where you were.
  void openDetail(String route) {
    final here = GoRouterState.of(this).uri.path;
    push('${tabPrefix(here)}$route');
  }
}

/// Accepts "238" or the site's slugged form "238-the-godfather".
int _id(Map<String, String> params) =>
    int.tryParse((params['id'] ?? '').split('-').first) ?? 0;

/// Detail route for an API kind + id (without the tab prefix).
String routeFor(MediaKind kind, int id) => switch (kind) {
  MediaKind.person => '/person/$id',
  MediaKind.tv || MediaKind.season || MediaKind.episode => '/tv/$id',
  MediaKind.movie => '/movie/$id',
};
