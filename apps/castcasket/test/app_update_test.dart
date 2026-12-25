import 'dart:convert';
import 'dart:typed_data';

import 'package:app_core/app_core.dart';
import 'package:castcasket/src/features/update/app_update.dart';
import 'package:castcasket/src/features/update/update_card.dart';
import 'package:castcasket/src/providers.dart';
import 'package:castcasket/src/theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _release(int build, {List<String>? envs}) => {
  'tag_name': 'v1.0.0-build.$build',
  'assets': [
    for (final env in envs ?? ['dev', 'prod'])
      {
        'name': 'castcasket-$env-v1.0.0-build.$build.apk',
        'browser_download_url': 'https://example.invalid/$env-$build.apk',
      },
  ],
};

class _FakeGitHub implements HttpClientAdapter {
  _FakeGitHub(this.releases, {this.status = 200});

  final List<Map<String, dynamic>> releases;
  final int status;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      jsonEncode(releases),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('newestUpdate', () {
    test('picks the highest newer build and the matching APK', () {
      final releases = [_release(9), _release(10), _release(8)];
      final update = newestUpdate(releases, installed: 8, env: 'prod')!;
      expect(update.build, 10);
      expect(update.apkUrl.path, '/prod-10.apk');
      expect(
        newestUpdate(releases, installed: 8, env: 'dev')!.apkUrl.path,
        '/dev-10.apk',
      );
    });

    test('is null when up to date', () {
      expect(newestUpdate([_release(5)], installed: 5, env: 'prod'), isNull);
      expect(newestUpdate([_release(5)], installed: 6, env: 'prod'), isNull);
    });

    test('skips releases without a matching APK and other tags', () {
      final releases = [
        {'tag_name': 'nightly', 'assets': <dynamic>[]},
        _release(7, envs: []),
        _release(6),
      ];
      expect(newestUpdate(releases, installed: 5, env: 'prod')!.build, 6);
    });
  });

  group('UpdateCard', () {
    Future<void> show(
      WidgetTester tester,
      _FakeGitHub github, {
      String repo = 'owner/app',
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            appConfigProvider.overrideWithValue(
              const AppConfig(
                env: 'prod',
                appName: 'Test',
                apiBaseUrl: 'https://example.invalid',
              ),
            ),
            updateRepoProvider.overrideWithValue(repo),
            installedBuildProvider.overrideWith((ref) async => 5),
            updateHttpClientProvider.overrideWithValue(
              Dio()..httpClientAdapter = github,
            ),
          ],
          child: MaterialApp(
            theme: siteTheme(Brightness.light),
            home: const Scaffold(body: UpdateCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final card = find.text('Update available');

    testWidgets('"Not now" hides it for a week, even from newer builds', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await show(tester, _FakeGitHub([_release(6)]));
      expect(card, findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(card, findsNothing);

      // Next start.
      await show(tester, _FakeGitHub([_release(7)]));
      expect(card, findsNothing);
    });

    testWidgets('comes back once the week is over', (tester) async {
      final longAgo = DateTime.now().subtract(
        updateSnooze + const Duration(minutes: 1),
      );
      SharedPreferences.setMockInitialValues({
        'update_snoozed_at': longAgo.millisecondsSinceEpoch,
      });
      await show(tester, _FakeGitHub([_release(6)]));
      expect(card, findsOneWidget);
    });

    testWidgets('stays hidden when up to date or the check fails', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await show(tester, _FakeGitHub([_release(5)]));
      expect(card, findsNothing);
      await show(tester, _FakeGitHub([_release(6)], status: 403));
      expect(card, findsNothing);
    });

    testWidgets('makes no request without a release repo', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final github = _FakeGitHub([_release(6)]);
      await show(tester, github, repo: '');
      expect(card, findsNothing);
      expect(github.calls, 0);
    });
  });
}
