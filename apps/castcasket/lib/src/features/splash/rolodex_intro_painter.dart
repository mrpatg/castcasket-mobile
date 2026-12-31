import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../brand.dart';

typedef _Casket = ({Path outline, Path rim, Path cross});

/// A stack of caskets, each bigger than the one in front, that flip open
/// toward the viewer one after another like Rolodex cards: one falls forward
/// off the bottom of the screen, the next swings up over the top. The first
/// card matches the native launch screen; behind the last one is the app.
class RolodexIntroPainter extends CustomPainter {
  RolodexIntroPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _caskets = 6;

  /// Card 0 is the launch screen, the rest are caskets.
  static const _cards = _caskets + 1;
  static const _firstFlip = 0.06;
  static const _flipLength = 0.3;

  static double _flipStart(int card) =>
      _firstFlip + (1 - _firstFlip - _flipLength) * card / (_cards - 1);

  /// When the last casket starts to open.
  static final lastFlip = _flipStart(_cards - 1);

  // Traced from assets/brand/logo.png, moved so that its middle is at 0, 0.
  static final _outline = Path()
    ..addPolygon(const [
      Offset(-150, -312),
      Offset(150, -312),
      Offset(230, -131),
      Offset(130, 312),
      Offset(-130, 312),
      Offset(-230, -131),
    ], true);
  static final _inside = Path()
    ..addPolygon(const [
      Offset(-127, -276),
      Offset(127, -276),
      Offset(193, -128),
      Offset(102, 276),
      Offset(-102, 276),
      Offset(-193, -128),
    ], true);
  static final _rim = Path.combine(PathOperation.difference, _outline, _inside);
  static final _cross = Path.combine(
    PathOperation.union,
    Path()..addRRect(
      RRect.fromLTRBR(-18.5, -112, 18.5, 129, const Radius.circular(10)),
    ),
    Path()..addRRect(
      RRect.fromLTRBR(-80.5, -52, 80.5, -15, const Radius.circular(10)),
    ),
  );

  static const _faces = [Brand.red, Brand.background, Brand.redCrest];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height / 2);

    // Back to front.
    for (var card = _cards - 1; card >= 0; card--) {
      final flip = Interval(
        _flipStart(card),
        math.min(1, _flipStart(card) + _flipLength),
        curve: Curves.easeInOutSine,
      ).transform(t);
      if (flip == 1) continue;

      canvas.save();
      if (flip > 0) canvas.transform(_hinge(size, flip, card.isEven).storage);
      if (card == 0) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.width + 2,
            height: size.height + 2,
          ),
          Paint()..color = _shade(Brand.background, flip),
        );
        canvas.scale(Brand.splashLogoSize / 1024);
        final light = Paint()..color = Brand.logo;
        canvas.drawPath(_rim, light);
        canvas.drawPath(_cross, light);
      } else {
        final (:outline, :rim, :cross) = _casketsFor(size)[card - 1];
        final light = Paint()..color = _shade(Brand.logo, flip);
        canvas.drawPath(
          outline,
          Paint()..color = _shade(_faces[(card - 1) % _faces.length], flip),
        );
        canvas.drawPath(rim, light);
        canvas.drawPath(cross, light);
      }
      canvas.restore();
    }
  }

  Size? _casketsSize;
  List<_Casket> _casketCache = const [];

  /// The caskets, smallest first. They are trimmed to the screen, because
  /// anything taller would swing past the viewer's eye and stop drawing.
  List<_Casket> _casketsFor(Size size) {
    if (size == _casketsSize) return _casketCache;
    _casketsSize = size;
    final screen = Path()
      ..addRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width + 2,
          height: size.height + 2,
        ),
      );
    // Big enough for its slanted sides to clear the corners of the screen.
    final cover = 1.25 * math.max(size.width / 260, size.height / 624);
    return _casketCache = [
      for (var i = 0; i < _caskets; i++)
        () {
          // Each grows by the same ratio, up to the one that covers all.
          final scale = cover * math.pow(0.24, 1 - i / (_caskets - 1));
          final matrix = Matrix4.diagonal3Values(scale, scale, 1).storage;
          Path fit(Path path) => Path.combine(
            PathOperation.intersect,
            path.transform(matrix),
            screen,
          );
          return (outline: fit(_outline), rim: fit(_rim), cross: fit(_cross));
        }(),
    ];
  }

  /// Turns a card about the bottom (or top) edge of the screen, toward the
  /// viewer. By a quarter turn it has left the screen.
  static Matrix4 _hinge(Size size, double flip, bool bottom) {
    final edge = bottom ? size.height / 2 : -size.height / 2;
    final angle = (bottom ? 1 : -1) * flip * math.pi / 2;
    return Matrix4.identity()
      ..setEntry(3, 2, 1 / (size.height * 1.6))
      ..translateByDouble(0, edge, 0, 1)
      ..rotateX(angle)
      ..translateByDouble(0, -edge, 0, 1);
  }

  /// Cards fall into shadow as they turn.
  static Color _shade(Color color, double flip) =>
      Color.lerp(color, Colors.black, flip * 0.45)!;

  @override
  bool shouldRepaint(RolodexIntroPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
