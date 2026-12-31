import 'dart:convert';

import 'package:app_core/app_core.dart';
import 'package:castcasket/src/app.dart';
import 'package:castcasket/src/features/account/account_screen.dart';
import 'package:castcasket/src/features/auth/google_account_picker.dart';
import 'package:castcasket/src/features/auth/session.dart';
import 'package:castcasket/src/providers.dart';
import 'package:castcasket/src/shell/app_shell.dart';
import 'package:castcasket/src/theme.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:material_ui/material_ui.dart';

class _FakePicker implements GoogleAccountPicker {
  _FakePicker(this.pick);

  final Future<String?> Function() pick;
  int signOuts = 0;

  @override
  Future<String?> pickAccount() => pick();

  @override
  Future<void> signOut() async => signOuts++;
}

class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.status, this.body);

  final int status;
  final Object body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Stands in for Google's Android plugin.
class _FakePlatform extends GoogleSignInPlatform {
  Object? error;
  InitParameters? initParams;

  @override
  Future<void> init(InitParameters params) async => initParams = params;

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters p) async {
    if (error != null) throw error!;
    return const AuthenticationResults(
      user: GoogleSignInUserData(email: 'pat@example.com', id: '1'),
      authenticationTokens: AuthenticationTokenData(idToken: 'id-token'),
    );
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<void> signOut(SignOutParams params) async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _user = {
  'token': 'session-token',
  'redirect': false,
  'user': {'id': 'u1', 'name': 'Pat', 'email': 'pat@example.com'},
};

final _button = find.text('Continue with Google');

Future<(ProviderContainer, _FakeServer)> _pump(
  WidgetTester tester, {
  GoogleAccountPicker? picker,
  int status = 200,
  Object body = _user,
}) async {
  final server = _FakeServer(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = server;
  final container = ProviderContainer(
    overrides: [
      apiProvider.overrideWithValue(CastCasketApi(dio)),
      tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
      googleAccountPickerProvider.overrideWithValue(picker),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: siteTheme(Brightness.light),
        // The app bar needs a router.
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const AccountScreen()),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, server);
}

void main() {
  testWidgets('picking an account signs in, signing out forgets it', (
    tester,
  ) async {
    final picker = _FakePicker(() async => 'id-token');
    final (container, server) = await _pump(tester, picker: picker);

    await tester.tap(_button);
    await tester.pumpAndSettle();

    expect(server.requests.first.path, '/api/auth/sign-in/social');
    expect(server.requests.first.data, {
      'provider': 'google',
      'idToken': {'token': 'id-token'},
    });
    expect(await container.read(tokenStoreProvider).read(), 'session-token');
    expect(find.text('pat@example.com'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(container.read(sessionProvider).value, isNull);
    expect(picker.signOuts, 1);
  });

  testWidgets('signing in from the Account tab opens Home', (tester) async {
    String? picked;
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = _FakeServer(200, _user);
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
          apiProvider.overrideWithValue(CastCasketApi(dio)),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          googleAccountPickerProvider.overrideWithValue(
            _FakePicker(() async => picked),
          ),
        ],
        child: const CastCasketApp(),
      ),
    );
    // Home has endless spinners here, so pumpAndSettle would time out.
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    int tab() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

    // Start the intro, then let it finish.
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await settle();
    expect(tab(), AppShell.homeIndex);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.person_outline),
      ),
    );
    await settle();
    expect(tab(), 4);

    // Closing the picker leaves you on the sign-in form.
    await tester.tap(_button);
    await settle();
    expect(tab(), 4);

    picked = 'id-token';
    await tester.tap(_button);
    await settle();
    expect(tab(), AppShell.homeIndex);
    expect(find.text('Your picks'), findsOneWidget);
  });

  testWidgets('closing the picker changes nothing', (tester) async {
    final (_, server) = await _pump(
      tester,
      picker: _FakePicker(() async => null),
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(server.requests, isEmpty);
    expect(_button, findsOneWidget);
    expect(find.textContaining("didn't work"), findsNothing);
  });

  testWidgets('an unconfirmed account with the same email is explained', (
    tester,
  ) async {
    await _pump(
      tester,
      picker: _FakePicker(() async => 'id-token'),
      status: 401,
      body: {'message': 'account not linked', 'code': 'OAUTH_LINK_ERROR'},
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(find.textContaining('not confirmed yet'), findsOneWidget);
  });

  testWidgets('a rejected token does not blame the password', (tester) async {
    await _pump(
      tester,
      picker: _FakePicker(() async => 'id-token'),
      status: 401,
      body: {'message': 'Invalid token', 'code': 'INVALID_TOKEN'},
    );
    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(find.textContaining("Google sign-in didn't work"), findsOneWidget);
    expect(find.text('Wrong email or password.'), findsNothing);
  });

  testWidgets('no button where Google sign-in is unavailable', (tester) async {
    await _pump(tester);
    expect(_button, findsNothing);
    expect(find.text('or with email'), findsNothing);
  });

  group('availability', () {
    GoogleAccountPicker? pickerFor(String clientId) {
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig(
              env: 'test',
              appName: 'Test',
              apiBaseUrl: 'https://example.test',
              googleServerClientId: clientId,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container.read(googleAccountPickerProvider);
    }

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('Android with a client ID only', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(pickerFor('web-client'), isNotNull);
      expect(pickerFor(''), isNull);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(pickerFor('web-client'), isNull);
    });
  });

  group('DeviceGoogleAccountPicker', () {
    late _FakePlatform platform;
    late DeviceGoogleAccountPicker picker;

    setUp(() {
      GoogleSignInPlatform.instance = platform = _FakePlatform();
      picker = DeviceGoogleAccountPicker(serverClientId: 'web-client');
    });

    GoogleSignInException canceled(String description) => GoogleSignInException(
      code: GoogleSignInExceptionCode.canceled,
      description: description,
    );

    test('asks for a token made out to the server', () async {
      expect(await picker.pickAccount(), 'id-token');
      expect(platform.initParams?.serverClientId, 'web-client');
    });

    test('closing the picker is not an error', () async {
      platform.error = canceled('activity is cancelled by the user.');
      expect(await picker.pickAccount(), isNull);
    });

    test('a setup problem reported as canceled is an error', () async {
      platform.error = canceled('[16] Account reauth failed.');
      await expectLater(picker.pickAccount(), throwsA(isA<ApiException>()));
    });

    test('dev builds show the details', () async {
      platform.error = const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: '[28444] Developer console is not set up correctly.',
      );
      await expectLater(
        DeviceGoogleAccountPicker(
          serverClientId: 'web-client',
          showDetails: true,
        ).pickAccount(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('28444'),
          ),
        ),
      );
    });
  });
}
