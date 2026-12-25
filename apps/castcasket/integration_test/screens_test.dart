import 'dart:io';

import 'package:castcasket/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Walks the main screens against the live site, in light and dark mode.
///
/// tool/ios-screenshots.sh does what the app can't: it acts on each
/// "SCREENSHOT name" line (captures the simulator, so the pictures include the
/// status bar and the keyboard) and "APPEARANCE name" line, then creates a
/// "name.done" file in SHOTS_DIR (simulator apps can read the Mac's files).
const _shotsDir = String.fromEnvironment('SHOTS_DIR');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('main screens', (tester) async {
    Future<void> waitUntil(String what, bool Function() done) async {
      final giveUp = DateTime.now().add(const Duration(seconds: 90));
      while (!done()) {
        if (DateTime.now().isAfter(giveUp)) fail('Timed out: $what');
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> waitFor(Finder finder) =>
        waitUntil('$finder', () => finder.evaluate().isNotEmpty);

    /// Prints a request for the script and waits until it is done.
    Future<void> ask(String request, String name) async {
      // ignore: avoid_print
      print('$request $name');
      if (_shotsDir.isEmpty) return;
      final done = File('$_shotsDir/$name.done');
      // Without pumping, so the app stays idle: on GitHub's Intel Macs one
      // capture can take minutes while the app is drawing.
      final giveUp = DateTime.now().add(const Duration(minutes: 5));
      while (!done.existsSync()) {
        if (DateTime.now().isAfter(giveUp)) fail('No reply: $request $name');
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }

    Future<void> shoot(String name) async {
      await tester.pump(const Duration(seconds: 1));
      await waitUntil(
        '$name to load',
        () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
      );
      // Let images and transitions finish.
      await tester.pump(const Duration(seconds: 3));
      await ask('SCREENSHOT', name);
    }

    Future<void> tapTab(IconData icon) => tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(icon),
      ),
    );

    void open(String route) =>
        GoRouter.of(tester.element(find.byType(NavigationBar))).go(route);

    app.main();
    await waitFor(find.byType(NavigationBar));

    for (final mode in ['light', 'dark']) {
      await ask('APPEARANCE', mode);
      open('/');
      await shoot('$mode-home');

      await tapTab(Icons.explore_outlined);
      await shoot('$mode-browse');

      // Not the tab, which would reopen the movie from the light pass.
      open('/search');
      await tester.pump(const Duration(seconds: 1));
      final searchField = find.byType(TextField).hitTestable();
      await tester.tap(searchField);
      await tester.enterText(searchField, 'the godfather');
      await waitFor(find.text('The Godfather'));
      await shoot('$mode-search');

      await tester.tap(find.text('The Godfather').first);
      await shoot('$mode-movie');

      open('/person/3084');
      await waitFor(find.text('Marlon Brando'));
      await shoot('$mode-person');

      await tapTab(Icons.person_outline);
      await shoot('$mode-account');
    }
  });
}
