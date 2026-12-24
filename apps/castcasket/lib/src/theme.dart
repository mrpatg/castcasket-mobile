import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// castcasket.com's colours, light and dark. Values come from the site's
/// design tokens (https://castcasket.com/styleguide.json); keep them in step
/// when the site changes. [border] is `line` there, [unknown] `unknownBar`.
@immutable
class SiteColors extends ThemeExtension<SiteColors> {
  const SiteColors({
    required this.canvas,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.border,
    required this.field,
    required this.primary,
    required this.onPrimary,
    required this.alive,
    required this.dead,
    required this.unknown,
  });

  static const light = SiteColors(
    canvas: Color(0xFFF6F2EE),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF1E1A1D),
    muted: Color(0xFF686364),
    border: Color(0xFFD9D5D2),
    field: Color(0xFFF4EFEB),
    primary: Color(0xFF8A3B2E),
    onPrimary: Color(0xFFFFFFFF),
    alive: Color(0xFF12804E),
    dead: Color(0xFF6E4A86),
    unknown: Color(0xFFCDCBCC),
  );

  static const dark = SiteColors(
    canvas: Color(0xFF141114),
    surface: Color(0xFF1F1A1E),
    ink: Color(0xFFEFE9E6),
    muted: Color(0xFF938E8E),
    border: Color(0xFF292629),
    field: Color(0xFF262024),
    primary: Color(0xFFE48C74),
    onPrimary: Color(0xFF1C1416),
    alive: Color(0xFF5CCF8F),
    dead: Color(0xFFC3A3DC),
    unknown: Color(0xFF433D40),
  );

  /// Page background.
  final Color canvas;

  /// Cards and sheets.
  final Color surface;

  /// Body text.
  final Color ink;

  /// Secondary text.
  final Color muted;
  final Color border;

  /// Text field fill.
  final Color field;
  final Color primary;
  final Color onPrimary;
  final Color alive;
  final Color dead;
  final Color unknown;

  static SiteColors of(BuildContext context) =>
      Theme.of(context).extension<SiteColors>() ?? light;

  @override
  SiteColors copyWith({
    Color? canvas,
    Color? surface,
    Color? ink,
    Color? muted,
    Color? border,
    Color? field,
    Color? primary,
    Color? onPrimary,
    Color? alive,
    Color? dead,
    Color? unknown,
  }) => SiteColors(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    border: border ?? this.border,
    field: field ?? this.field,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    alive: alive ?? this.alive,
    dead: dead ?? this.dead,
    unknown: unknown ?? this.unknown,
  );

  @override
  SiteColors lerp(SiteColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SiteColors(
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      border: l(border, other.border),
      field: l(field, other.field),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      alive: l(alive, other.alive),
      dead: l(dead, other.dead),
      unknown: l(unknown, other.unknown),
    );
  }
}

/// Corner radii from the site's style guide.
const kCardRadius = 16.0;
const kInputRadius = 12.0;
const kChipRadius = 8.0;

ThemeData siteTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? SiteColors.dark : SiteColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: brightness,
      ).copyWith(
        primary: c.primary,
        onPrimary: c.onPrimary,
        surface: c.canvas,
        onSurface: c.ink,
        onSurfaceVariant: c.muted,
        surfaceContainerLowest: c.surface,
        surfaceContainerLow: c.surface,
        surfaceContainer: c.surface,
        surfaceContainerHigh: c.field,
        surfaceContainerHighest: c.field,
        outline: c.border,
        outlineVariant: c.border,
      );
  final base = ThemeData(
    colorScheme: scheme,
    brightness: brightness,
    fontFamily: 'Open Sans',
    scaffoldBackgroundColor: c.canvas,
    extensions: [c],
  );
  final text = base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink);
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final buttonText = const TextStyle(
    fontFamily: 'Open Sans',
    fontWeight: FontWeight.w600,
    fontSize: 15,
  );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.canvas,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: c.border)),
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      systemOverlayStyle: brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: BorderSide(color: c.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: pill,
        textStyle: buttonText,
        minimumSize: const Size(0, 44),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        side: BorderSide(color: c.border),
        shape: pill,
        textStyle: buttonText,
        minimumSize: const Size(0, 44),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kInputRadius),
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kInputRadius),
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kInputRadius),
        borderSide: BorderSide(color: c.primary, width: 1.5),
      ),
      hintStyle: TextStyle(color: c.muted),
    ),
    dividerTheme: DividerThemeData(color: c.border, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c.border),
      ),
    ),
    listTileTheme: ListTileThemeData(iconColor: c.muted),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: c.primary.withValues(alpha: 0.14),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? c.primary : c.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Open Sans',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? c.primary : c.muted,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.primary,
      unselectedLabelColor: c.muted,
      indicatorColor: c.primary,
      dividerColor: c.border,
      labelStyle: const TextStyle(
        fontFamily: 'Open Sans',
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
  );
}
