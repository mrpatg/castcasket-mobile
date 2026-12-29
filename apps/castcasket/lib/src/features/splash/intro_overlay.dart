import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../brand.dart';
import 'rolodex_intro_painter.dart';

/// Plays the intro once over [child] when the app starts: red fluid fills the
/// casket, floods the black launch screen, then washes off the top to show the
/// app, which has been loading underneath the whole time.
///
/// Tapping skips ahead to the wash-off. With "remove animations" on, the phone
/// goes straight to the app.
class IntroOverlay extends StatefulWidget {
  const IntroOverlay({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 2200);

  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: IntroOverlay.duration,
  )..addStatusListener(_onStatus);
  bool _started = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
      return;
    }
    // Start after the first frame, which is slow to build, so that the
    // beginning isn't skipped.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status.isCompleted) setState(() => _done = true);
  }

  void _skip() {
    if (_controller.value < RolodexIntroPainter.lastFlip) {
      _controller.forward(from: RolodexIntroPainter.lastFlip);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_done)
          ExcludeSemantics(
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _skip,
                child: RepaintBoundary(
                  child: CustomPaint(painter: RolodexIntroPainter(_controller)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Draws the intro at [progress] (0 to 1).
class IntroPainter extends CustomPainter {
  IntroPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  /// When the red starts to leave the screen.
  static const washStart = 0.62;

  static const _fill = Interval(0, 0.42, curve: Curves.easeInOutSine);
  static const _flood = Interval(0.32, 0.6, curve: Curves.easeInOutCubic);
  static const _wash = Interval(washStart, 1, curve: Curves.easeInOutCubic);

  // Traced from assets/brand/logo.png, in its 1024px square.
  static final _inside = Path()
    ..addPolygon(const [
      Offset(386, 236),
      Offset(640, 236),
      Offset(706, 384),
      Offset(614, 789),
      Offset(411, 789),
      Offset(320, 384),
    ], true);
  static final _logo = Path()
    ..fillType = PathFillType.evenOdd
    ..addPolygon(const [
      Offset(362, 200),
      Offset(663, 200),
      Offset(743, 381),
      Offset(643, 825),
      Offset(382, 825),
      Offset(282, 381),
    ], true)
    ..addPath(_inside, Offset.zero)
    ..addPath(_cross, Offset.zero);
  static final _cross = Path.combine(
    PathOperation.union,
    Path()..addRRect(
      RRect.fromLTRBR(494, 400, 531, 641, const Radius.circular(10)),
    ),
    Path()..addRRect(
      RRect.fromLTRBR(432, 460, 593, 497, const Radius.circular(10)),
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final fill = _fill.transform(t);
    final flood = _flood.transform(t);
    final wash = _wash.transform(t);
    final screen = Offset.zero & size;
    final swell = size.height * 0.035;
    // How far the paler crest runs ahead of (or trails) the deep red.
    final crest = size.height * 0.07;

    canvas.save();
    if (wash > 0) {
      // Everything below this edge is already the app.
      final y = _lerp(size.height + 2 * swell, -2 * swell, wash);
      canvas.clipPath(_wave(screen, y, swell, t * 9, above: true));
    }
    canvas.drawRect(screen, Paint()..color = Brand.background);

    canvas.save();
    final scale = Brand.splashLogoSize / 1024;
    canvas.translate(
      (size.width - Brand.splashLogoSize) / 2,
      (size.height - Brand.splashLogoSize) / 2,
    );
    canvas.scale(scale);
    if (fill > 0) {
      canvas.save();
      canvas.clipPath(_inside);
      final box = _inside.getBounds().inflate(1);
      final y = _lerp(box.bottom + 60, box.top - 60, fill);
      canvas.drawPath(_wave(box, y - 34, 20, t * 22 + 2), _crestPaint);
      canvas.drawPath(_wave(box, y, 20, t * 26), _redPaint);
      canvas.restore();
    }
    canvas.restore();

    if (flood > 0) {
      final y = _lerp(size.height + crest + 2 * swell, -2 * swell, flood);
      canvas.drawPath(_wave(screen, y - crest, swell, t * 11 + 2), _crestPaint);
      canvas.drawPath(_wave(screen, y, swell, t * 13), _redPaint);
    }
    if (wash > 0) {
      final y = _lerp(size.height + 2 * swell, -2 * swell, wash) - crest;
      canvas.drawPath(_wave(screen, y, swell, t * 11 + 2), _crestPaint);
    }

    canvas.translate(
      (size.width - Brand.splashLogoSize) / 2,
      (size.height - Brand.splashLogoSize) / 2,
    );
    canvas.scale(scale);
    canvas.drawPath(_logo, Paint()..color = Brand.logo);
    canvas.restore();
  }

  static final _redPaint = Paint()..color = Brand.red;
  static final _crestPaint = Paint()..color = Brand.redCrest;

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// The part of [box] below (or [above]) a wavy surface around height [y].
  static Path _wave(
    Rect box,
    double y,
    double swell,
    double phase, {
    bool above = false,
  }) {
    const steps = 48;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final x = i / steps;
      final dy =
          math.sin(x * math.pi * 2.2 + phase) * 0.7 +
          math.sin(x * math.pi * 4.6 - phase * 0.7) * 0.3;
      final point = Offset(box.left + box.width * x, y + dy * swell);
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    final edge = above ? math.min(box.top, y - swell) : box.bottom + swell;
    return path
      ..lineTo(box.right, edge)
      ..lineTo(box.left, edge)
      ..close();
  }

  @override
  bool shouldRepaint(IntroPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
