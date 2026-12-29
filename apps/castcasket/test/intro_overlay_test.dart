import 'package:castcasket/src/features/splash/intro_overlay.dart';
import 'package:castcasket/src/features/splash/rolodex_intro_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final painter = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is RolodexIntroPainter,
  );

  Future<int Function()> pumpApp(
    WidgetTester tester, {
    bool disableAnimations = false,
  }) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
          child: IntroOverlay(child: child!),
        ),
        home: TextButton(onPressed: () => taps++, child: const Text('App')),
      ),
    );
    return () => taps;
  }

  testWidgets('plays once, then hands touches to the app', (tester) async {
    final taps = await pumpApp(tester);
    expect(find.text('App'), findsOneWidget);
    expect(painter, findsOneWidget);

    await tester.pump();
    await tester.pump(IntroOverlay.duration + const Duration(milliseconds: 1));
    await tester.pump();
    expect(painter, findsNothing);

    await tester.tap(find.text('App'));
    expect(taps(), 1);
  });

  testWidgets('a tap skips ahead without reaching the app', (tester) async {
    final taps = await pumpApp(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tapAt(tester.getCenter(painter));
    await tester.pump();
    // Shorter than what was left of the full intro.
    await tester.pump(IntroOverlay.duration * 0.5);
    await tester.pump();
    expect(painter, findsNothing);
    expect(taps(), 0);
  });

  testWidgets('is skipped when animations are turned off', (tester) async {
    await pumpApp(tester, disableAnimations: true);
    expect(painter, findsNothing);
  });
}
