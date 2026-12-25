import 'dart:io';

import 'package:castcasket/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Walks the main screens against the live site. tool/ios-screenshots.sh
/// watches for the "SCREENSHOT name" lines and captures the simulator, so the
/// pictures include the status bar and the keyboard. It creates a "name.done"
/// file in SHOTS_DIR after each one (simulator apps can read the Mac's files).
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

    Future<void> shoot(String name) async {
      await tester.pump(const Duration(seconds: 1));
      await waitUntil(
        '$name to load',
        () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
      );
      // Let images and transitions finish.
      await tester.pump(const Duration(seconds: 3));
      // ignore: avoid_print
      print('SCREENSHOT $name');
      if (_shotsDir.isEmpty) return;
      final done = File('$_shotsDir/$name.done');
      // Without pumping, so the app stays idle: on GitHub's Intel Macs one
      // capture can take minutes while the app is drawing.
      final giveUp = DateTime.now().add(const Duration(minutes: 5));
      while (!done.existsSync()) {
        if (DateTime.now().isAfter(giveUp)) fail('No screenshot of $name');
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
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
    await shoot('home');

    await tapTab(Icons.explore_outlined);
    await shoot('browse');

    await tapTab(Icons.search);
    await tester.pump(const Duration(seconds: 1));
    final searchField = find.byType(TextField).hitTestable();
    await tester.tap(searchField);
    await tester.enterText(searchField, 'the godfather');
    await waitFor(find.text('The Godfather'));
    await shoot('search');

    await tester.tap(find.text('The Godfather').first);
    await shoot('movie');

    open('/person/3084');
    await waitFor(find.text('Marlon Brando'));
    await shoot('person');

    await tapTab(Icons.person_outline);
    await shoot('account');
  });
}
