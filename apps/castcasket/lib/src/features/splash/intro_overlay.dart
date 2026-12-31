import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'rolodex_intro_painter.dart';

/// Plays the intro once over [child] when the app starts: a stack of caskets
/// flips open toward the viewer, the last one onto the app, which has been
/// loading underneath the whole time.
///
/// Tapping skips ahead to the last casket. With "remove animations" on, the
/// phone goes straight to the app.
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
