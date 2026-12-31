import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// CastCasket brand values. Keep in sync with flutter_native_splash.yaml.
abstract final class Brand {
  /// Site theme colour (castcasket.com `theme-color`), used by the splash.
  /// The full palette is in theme.dart.
  static const background = Color(0xFF141114);

  /// The site icon's red, and a paler shade of it, for the intro's caskets.
  static const red = Color(0xFF8A3B2E);
  static const redCrest = Color(0xFFB5523F);

  /// The colour of [logoAsset].
  static const logo = Color(0xFFECE4EC);

  static const logoAsset = 'assets/brand/logo.png';

  /// Side of the square [logoAsset] is drawn in at launch, matching the size
  /// the native launch screen gives it: 256 on iOS, smaller on Android 12+.
  static double get splashLogoSize =>
      defaultTargetPlatform == TargetPlatform.iOS ? 256 : 160;

  static const tagline = 'Who from the cast is still alive?';
}
