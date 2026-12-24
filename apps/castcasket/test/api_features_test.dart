import 'dart:convert';
import 'dart:typed_data';

import 'package:castcasket/src/features/collections/collections.dart';
import 'package:castcasket/src/features/lists/list_screen.dart';
import 'package:castcasket/src/features/title/title_screen.dart';
import 'package:castcasket/src/providers.dart';
import 'package:castcasket/src/theme.dart';
import 'package:castcasket/src/widgets/report_mistake.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Answers requests from [routes] by path; remembers every request.
class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.routes);

  final Object? Function(RequestOptions) Function(String path) routes;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = routes(options.path)(options);
    return ResponseBody.fromString(
      jsonEncode(body ?? {'error': 'Not found'}),
      body == null ? 404 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _title(int id) => {
  'kind': 'movie',
  'id': id,
  'title': 'Movie $id',
  'path': '/movie/$id',
  'year': 1970,
  'castTotal': 10,
  'alive': 4,
  'dead': 6,
  'unknown': 0,
  'percentDead': 60,
  'genres': ['western'],
};

Future<_FakeServer> _pump(
  WidgetTester tester,
  Widget child,
  Object? Function(RequestOptions) Function(String path) routes,
) async {
  final server = _FakeServer(routes);
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = server;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiProvider.overrideWithValue(CastCasketApi(dio))],
      child: MaterialApp(
        theme: siteTheme(Brightness.light),
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return server;
}

final _mainList = find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .first;

void main() {
  testWidgets('a list loads its next page and filters by kind', (tester) async {
    final server = await _pump(
      tester,
      const CuratedListBody(name: ListName.mostGone),
      (path) => (o) {
        final page = o.queryParameters['page'] as int? ?? 1;
        final kind = o.queryParameters['kind'];
        if (kind == 'tv') {
          return {
            'name': 'most-gone',
            'items': <Object>[],
            'filters': {'kind': 'tv'},
            'genres': <Object>[],
            'page': 1,
            'limit': 30,
            'total': 0,
            'totalPages': 0,
            'hasMore': false,
          };
        }
        return {
          'name': 'most-gone',
          'heading': 'Most of the cast gone',
          'items': [for (var i = 0; i < 3; i++) _title(page * 100 + i)],
          'filters': <String, Object?>{},
          'genres': [
            {'slug': 'western', 'name': 'Western', 'count': 6},
          ],
          'page': page,
          'limit': 30,
          'total': 6,
          'totalPages': 2,
          'hasMore': page < 2,
        };
      },
    );

    // The first page is short, so the second loads to fill the screen.
    expect(find.text('Movie 100'), findsOneWidget);
    expect(find.text('6 matches'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Movie 202'),
      200,
      scrollable: _mainList,
    );
    expect(find.text('Movie 202'), findsOneWidget);
    expect(
      server.requests.map((r) => r.queryParameters['page']),
      containsAllInOrder([1, 2]),
    );

    await tester.scrollUntilVisible(
      find.text('Shows'),
      -200,
      scrollable: _mainList,
    );
    await tester.tap(find.text('Shows'));
    await tester.pumpAndSettle();
    expect(server.requests.last.queryParameters['kind'], 'tv');
    expect(find.text('Nothing matches these filters.'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('no filter row against a server without filters', (tester) async {
    await _pump(
      tester,
      const CuratedListBody(name: ListName.mostGone),
      (path) =>
          (o) => {
            'name': 'most-gone',
            'items': [_title(1)],
          },
    );
    expect(find.text('Movie 1'), findsOneWidget);
    expect(find.text('Movies'), findsNothing);
  });

  testWidgets('featured collections stay hidden when there are none', (
    tester,
  ) async {
    await _pump(
      tester,
      const FeaturedCollections(),
      (path) =>
          (o) => {'view': 'live', 'items': <Object>[], 'hasMore': false},
    );
    expect(find.textContaining('collection'), findsNothing);
  });

  testWidgets('featured collections stay hidden when the endpoint 404s', (
    tester,
  ) async {
    await _pump(
      tester,
      const FeaturedCollections(),
      (path) =>
          (o) => null,
    );
    expect(find.textContaining('collection'), findsNothing);
  });

  testWidgets('report a mistake sends the picked problem and note', (
    tester,
  ) async {
    final server = await _pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showReportMistake(
            context,
            kind: ReportKind.person,
            id: 9201,
            name: 'Jane Doe',
          ),
          child: const Text('open'),
        ),
      ),
      (path) =>
          (o) => {'ok': true, 'id': 1, 'count': 1},
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dates are wrong'));
    await tester.enterText(find.byType(TextField), 'Born in 1950');
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();

    final sent = server.requests.last;
    expect(sent.path, '/api/v1/reports');
    expect(sent.data, {
      'kind': 'person',
      'id': 9201,
      'problem': 'dates',
      'note': 'Born in 1950',
    });
    expect(find.text('Thanks, we will take a look.'), findsOneWidget);
  });

  testWidgets('a title says why details are missing and checks again', (
    tester,
  ) async {
    const warning = "Wikidata couldn't be reached.";
    var calls = 0;
    await _pump(
      tester,
      const TitleScreen(kind: MediaKind.movie, id: 1),
      (path) =>
          (o) => {
            ..._title(1),
            'stats': {'verdict': 'Mostly gone'},
            'cast': <Object>[],
            'warnings': [if (calls++ == 0) warning],
          },
    );
    expect(find.text(warning), findsOneWidget);
    await tester.tap(find.text('Check again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text(warning), findsNothing);
  });
}
