import 'package:app_core/app_core.dart';
import 'package:castcasket/src/app.dart';
import 'package:castcasket/src/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('opens Home with a five-tab bar and switches tabs', (
    tester,
  ) async {
    // Tall enough for the "Try" examples, which change hourly, to wrap without
    // pushing the sign-up card out of the lazily built list.
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              env: 'test',
              appName: 'Test',
              apiBaseUrl: 'https://example.invalid',
            ),
          ),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        ],
        child: const CastCasketApp(),
      ),
    );
    // Splash → Home once the (empty) session resolves.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Let the intro finish.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Make your picks'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.person_outline),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Sign in'), findsWidgets);

    // About is reachable without an account.
    final about = find.text('About, privacy and terms');
    await tester.ensureVisible(about);
    await tester.pump();
    await tester.tap(about);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('How alive or dead is decided'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Privacy policy'),
      200,
      scrollable: find
          .ancestor(
            of: find.text('How alive or dead is decided'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Privacy policy'), findsOneWidget);
  });
}
