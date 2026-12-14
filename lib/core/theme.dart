// Pathik 2.0 — "calm surfaces, one confident green". Same tokens as src/styles/theme.css on the web.
import 'package:material_ui/material_ui.dart';

/// The colour tokens. Light = src/styles/theme.css on the web; dark is Pathik's own green-tinted night palette.
class Palette {
  final Color background;
  final Color foreground;
  final Color card;
  final Color primary;
  final Color secondary;
  final Color secondaryFg;
  final Color muted;
  final Color mutedFg;
  final Color border;
  final Color destructive;
  final Color transport;
  final Color transportTint;
  final Color food;
  final Color hotels;
  final Color warn;
  final Color warnBg;
  final Color warnBorder;
  final Color warnFg;
  const Palette({required this.background, required this.foreground, required this.card, required this.primary, required this.secondary, required this.secondaryFg, required this.muted, required this.mutedFg, required this.border, required this.destructive, required this.transport, required this.transportTint, required this.food, required this.hotels, required this.warn, required this.warnBg, required this.warnBorder, required this.warnFg});
}

const lightPalette = Palette(
  background: Color(0xFFFAF8F3),
  foreground: Color(0xFF16211C),
  card: Colors.white,
  primary: Color(0xFF0B5D45),
  secondary: Color(0xFFE3F0EA),
  secondaryFg: Color(0xFF08402F),
  muted: Color(0xFFEFEBE3),
  mutedFg: Color(0xFF5B6B63),
  border: Color(0xFFE6E1D6),
  destructive: Color(0xFFC8323A),
  transport: Color(0xFF1D4ED8),
  transportTint: Color(0xFFEEF2FF),
  food: Color(0xFFC8323A),
  hotels: Color(0xFF6D28D9),
  warn: Color(0xFFB45309),
  warnBg: Color(0xFFFDF3E7),
  warnBorder: Color(0xFFF2D9B8),
  warnFg: Color(0xFF8A3F05),
);

const darkPalette = Palette(
  background: Color(0xFF0F1714),
  foreground: Color(0xFFE4ECE7),
  card: Color(0xFF17211D),
  primary: Color(0xFF2E8B6A),
  secondary: Color(0xFF1D3A2F),
  secondaryFg: Color(0xFFBFE3D3),
  muted: Color(0xFF1F2A25),
  mutedFg: Color(0xFF9AABA2),
  border: Color(0xFF2A3732),
  destructive: Color(0xFFE5555C),
  transport: Color(0xFF4F7BEA),
  transportTint: Color(0xFF1A2340),
  food: Color(0xFFE5555C),
  hotels: Color(0xFF9F7AEA),
  warn: Color(0xFFE89B3F),
  warnBg: Color(0xFF2B2114),
  warnBorder: Color(0xFF5A4220),
  warnFg: Color(0xFFF3C27E),
);

/// Current palette. Set by [Appearance] before the app (re)builds, so `C.primary` etc. always match the theme.
class C {
  static Palette p = lightPalette;
  static Color get background => p.background;
  static Color get foreground => p.foreground;
  static Color get card => p.card;
  static Color get primary => p.primary;
  static Color get secondary => p.secondary;
  static Color get secondaryFg => p.secondaryFg;
  static Color get muted => p.muted;
  static Color get mutedFg => p.mutedFg;
  static Color get border => p.border;
  static Color get destructive => p.destructive;
  static Color get transport => p.transport;
  static Color get transportTint => p.transportTint;
  static Color get food => p.food;
  static Color get hotels => p.hotels;
  static Color get warn => p.warn;
  static Color get warnBg => p.warnBg;
  static Color get warnBorder => p.warnBorder;
  static Color get warnFg => p.warnFg;
}

const display = 'AnekBangla';
const body = 'NotoSerifBengali';

ThemeData buildTheme(Brightness b) {
  C.p = b == Brightness.dark ? darkPalette : lightPalette;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(brightness: b, seedColor: C.primary, onPrimary: Colors.white, surfaceContainer: C.card, surfaceContainerLow: C.card, surfaceContainerHigh: C.muted, error: C.destructive, primary: C.primary, surface: C.background, onSurface: C.foreground, secondaryContainer: C.secondary, onSecondaryContainer: C.secondaryFg, outlineVariant: C.border),
    scaffoldBackgroundColor: C.background,
    fontFamily: body,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineLarge: TextStyle(fontFamily: display, fontWeight: FontWeight.w700, color: C.foreground),
      headlineMedium: TextStyle(fontFamily: display, fontWeight: FontWeight.w700, color: C.foreground),
      headlineSmall: TextStyle(fontFamily: display, fontWeight: FontWeight.w600, color: C.foreground),
      titleLarge: TextStyle(fontFamily: display, fontWeight: FontWeight.w600, color: C.foreground, fontSize: 20),
      titleMedium: TextStyle(fontFamily: display, fontWeight: FontWeight.w600, color: C.foreground, fontSize: 17),
    ),
    appBarTheme: AppBarTheme(backgroundColor: C.background, foregroundColor: C.foreground, elevation: 0, scrolledUnderElevation: 0, titleTextStyle: TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: 22, color: C.foreground)),
    cardTheme: CardThemeData(color: C.card, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: C.border))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.card,
      indicatorColor: C.secondary,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(fontSize: 12, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400, color: s.contains(WidgetState.selected) ? C.primary : C.mutedFg)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? C.primary : C.mutedFg)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: C.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: C.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: C.primary, width: 1.5)),
    ),
    chipTheme: base.chipTheme.copyWith(backgroundColor: C.card, selectedColor: C.secondary, side: BorderSide(color: C.border), shape: const StadiumBorder()),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: C.primary, foregroundColor: Colors.white),
    dividerTheme: DividerThemeData(color: C.border, space: 1),
  );
}
