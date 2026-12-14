// Pathik 2.0 — "calm surfaces, one confident green". Same tokens as src/styles/theme.css on the web.
import 'package:material_ui/material_ui.dart';

class C {
  static const background = Color(0xFFFAF8F3);
  static const foreground = Color(0xFF16211C);
  static const card = Colors.white;
  static const primary = Color(0xFF0B5D45);
  static const secondary = Color(0xFFE3F0EA);
  static const secondaryFg = Color(0xFF08402F);
  static const muted = Color(0xFFEFEBE3);
  static const mutedFg = Color(0xFF5B6B63);
  static const border = Color(0xFFE6E1D6);
  static const destructive = Color(0xFFC8323A);
  static const transport = Color(0xFF1D4ED8);
  static const transportTint = Color(0xFFEEF2FF);
  static const food = Color(0xFFC8323A);
  static const hotels = Color(0xFF6D28D9);
  static const warn = Color(0xFFB45309);
  static const warnBg = Color(0xFFFDF3E7);
  static const warnBorder = Color(0xFFF2D9B8);
  static const warnFg = Color(0xFF8A3F05);
}

const display = 'AnekBangla';
const body = 'NotoSerifBengali';

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.primary, primary: C.primary, surface: C.background, onSurface: C.foreground, secondaryContainer: C.secondary, onSecondaryContainer: C.secondaryFg, outlineVariant: C.border),
    scaffoldBackgroundColor: C.background,
    fontFamily: body,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineLarge: const TextStyle(fontFamily: display, fontWeight: FontWeight.w700, color: C.foreground),
      headlineMedium: const TextStyle(fontFamily: display, fontWeight: FontWeight.w700, color: C.foreground),
      headlineSmall: const TextStyle(fontFamily: display, fontWeight: FontWeight.w600, color: C.foreground),
      titleLarge: const TextStyle(fontFamily: display, fontWeight: FontWeight.w600, color: C.foreground, fontSize: 20),
      titleMedium: const TextStyle(fontFamily: display, fontWeight: FontWeight.w600, color: C.foreground, fontSize: 17),
    ),
    appBarTheme: const AppBarTheme(backgroundColor: C.background, foregroundColor: C.foreground, elevation: 0, scrolledUnderElevation: 0, titleTextStyle: TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: 22, color: C.foreground)),
    cardTheme: CardThemeData(color: C.card, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: C.border))),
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
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: C.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: C.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: const BorderSide(color: C.primary, width: 1.5)),
    ),
    chipTheme: base.chipTheme.copyWith(backgroundColor: C.card, selectedColor: C.secondary, side: const BorderSide(color: C.border), shape: const StadiumBorder()),
    dividerTheme: const DividerThemeData(color: C.border, space: 1),
  );
}
