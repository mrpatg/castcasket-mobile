import 'package:material_ui/material_ui.dart';

/// CastCasket brand values. Keep in sync with flutter_native_splash.yaml.
abstract final class Brand {
  /// Site theme colour (castcasket.com `theme-color`).
  static const background = Color(0xFF141114);

  /// Seed for the Material colour scheme.
  static const seed = Color(0xFF6B4E9B);

  static const logoAsset = 'assets/brand/logo.png';
  static const tagline = 'Who from the cast is still alive?';
}
