import 'dart:convert';
import 'dart:io';

import 'package:app_core/app_core.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:castcasket/src/app.dart';
import 'package:castcasket/src/features/account/my_stats.dart';
import 'package:castcasket/src/format.dart';
import 'package:castcasket/src/providers.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _photo = 'https://photos.example.test/pat.jpg';

/// A signed-in user's server. [tally] can change between requests.
class _FakeServer implements HttpClientAdapter {
  _FakeServer({this.image});

  final String? image;
  Map<String, Object?> tally = {
    'alive': 1234,
    'dead': 56,
    'percentDead': 4,
    'label': 'Classic taste',
    'people': {'count': 1, 'alive': 1, 'dead': 0, 'unknown': 0},
    'titles': {'count': 3, 'checked': 2, 'alive': 1226, 'dead': 53},
    'picks': {'lists': 1, 'alive': 7, 'dead': 3},
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = switch (options.path) {
      '/api/auth/get-session' => {
        'user': {
          'id': 'u1',
          'name': 'Pat',
          'email': 'pat@example.com',
          'emailVerified': true,
          'image': image,
        },
      },
      '/api/v1/me/stats' => {'tally': tally},
      '/api/v1/me/picks' => {
        'items': [
          {'id': 'a', 'name': 'Cheers crew', 'count': 10},
        ],
      },
      _ => {'items': <Object>[], 'results': <Object>[]},
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakeServer server, {
  double width = 412,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = InMemoryTokenStore();
  await store.write('token');
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = server;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            env: 'test',
            appName: 'Test',
            apiBaseUrl: 'https://example.test',
          ),
        ),
        tokenStoreProvider.overrideWithValue(store),
        apiProvider.overrideWithValue(CastCasketApi(dio)),
      ],
      child: const CastCasketApp(),
    ),
  );
  // Start the intro, then let it finish.
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await _settle(tester);
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await _settle(tester);
}

Finder _in(Type type, String text) =>
    find.descendant(of: find.byType(type), matching: find.textContaining(text));

void main() {
  // Real letter widths: the header has to fit.
  setUpAll(() async {
    final loader = FontLoader('Open Sans');
    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      final bytes = File('assets/fonts/OpenSans-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  testWidgets('photo and score in the header, on Account and on My picks', (
    tester,
  ) async {
    await _pump(tester, _FakeServer(image: _photo));
    expect(_in(ScorePill, '1,234'), findsOneWidget);
    expect(_in(ScorePill, '56'), findsOneWidget);
    expect(
      tester
          .widget<CachedNetworkImage>(
            find.descendant(
              of: find.byType(UserAvatar),
              matching: find.byType(CachedNetworkImage),
            ),
          )
          .imageUrl,
      _photo,
    );

    await tester.tap(find.byType(ScorePill));
    await _settle(tester);
    expect(_in(TallyCard, '1,234 alive'), findsOneWidget);
    expect(_in(TallyCard, '4% gone. Classic taste'), findsOneWidget);
    expect(_in(TallyCard, '1 person you follow: 1 alive'), findsOneWidget);
    expect(_in(TallyCard, 'still counting some'), findsOneWidget);
    expect(_in(TallyCard, 'Your picks: 7 alive, 3 dead'), findsOneWidget);

    await _openTab(tester, 'Picks');
    expect(find.text('Cheers crew'), findsOneWidget);
    expect(find.textContaining('7 alive'), findsOneWidget);
  });

  testWidgets('fits a small phone', (tester) async {
    await _pump(tester, _FakeServer(image: _photo), width: 360);
    expect(_in(ScorePill, '1,234'), findsOneWidget);
    // With a back button too.
    GoRouter.of(tester.element(find.byType(ScorePill)))
        .push('/browse/lists/most-gone');
    await _settle(tester);
    expect(find.byType(BackButton), findsOneWidget);
    expect(_in(ScorePill, '1,234'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a photo or anything counted', (tester) async {
    final server = _FakeServer()..tally = {'alive': 0, 'dead': 0};
    await _pump(tester, server);
    expect(_in(UserAvatar, 'P'), findsOneWidget);
    expect(_in(ScorePill, '0'), findsNothing);
  });

  testWidgets('counts again when you come back to the app', (tester) async {
    final server = _FakeServer();
    await _pump(tester, server);
    server.tally = {'alive': 9, 'dead': 8};
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await _settle(tester);
    expect(_in(ScorePill, '9'), findsOneWidget);
  });

  test('formatCount', () {
    expect(formatCount(7), '7');
    expect(formatCount(1234567), '1,234,567');
    expect(formatCount(9999, short: true), '9,999');
    expect(formatCount(12345, short: true), '12k');
  });
}
