import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/about/about_screen.dart';
import 'features/home/home_screen.dart';
import 'features/person/person_screen.dart';
import 'features/search/search_screen.dart';
import 'features/title/title_screen.dart';

/// Routes mirror the website's paths (/movie/{id}, /tv/{id}, /person/{id}) so
/// deep links from castcasket.com can be wired up later.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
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

/// Accepts "238" or the site's slugged form "238-the-godfather".
int _id(Map<String, String> params) =>
    int.tryParse((params['id'] ?? '').split('-').first) ?? 0;

/// Turns an API `path` like "/movie/238-the-godfather" into an app route.
String routeFor(MediaKind kind, int id) => switch (kind) {
  MediaKind.person => '/person/$id',
  MediaKind.tv || MediaKind.season || MediaKind.episode => '/tv/$id',
  MediaKind.movie => '/movie/$id',
};
