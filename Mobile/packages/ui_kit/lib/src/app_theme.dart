import 'package:flutter/material.dart';

import 'tokens.dart';

/// One theme for the whole app: Tajawal font, Zabbat colours, rounded cards and fields.
/// The same build repeats for light and dark; only the palette differs.
class AppTheme {
  static const seed = Z.primary;

  static ThemeData light() => _build(const Palette(Brightness.light));

  static ThemeData dark() => _build(const Palette(Brightness.dark));

  static ThemeData _build(Palette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: p.brightness,
      primary: p.primary,
      secondary: p.accent,
      surface: p.surface,
      error: p.danger,
    );
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: Z.r16, borderSide: BorderSide(color: c, width: w));
    final base = p.isDark ? ThemeData.dark() : ThemeData.light();
    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      // The font comes from the package, so this prefix is required for ThemeData to find it.
      fontFamily: 'packages/ui_kit/Tajawal',
      package: 'ui_kit',
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      dividerColor: p.line,
      textTheme: base.textTheme.apply(fontFamily: 'packages/ui_kit/Tajawal', bodyColor: p.ink, displayColor: p.ink),
      iconTheme: IconThemeData(color: p.inkSoft),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: 'Tajawal', package: 'ui_kit', fontSize: 20, fontWeight: FontWeight.w800, color: p.ink),
      ),
      cardTheme: CardThemeData(color: p.surface, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: Z.r16)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(p.line),
        enabledBorder: border(p.line),
        focusedBorder: border(p.primary, 2),
        errorBorder: border(p.danger),
        labelStyle: TextStyle(color: p.inkSoft),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: const RoundedRectangleBorder(borderRadius: Z.r16),
          textStyle: const TextStyle(fontFamily: 'Tajawal', package: 'ui_kit', fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.primaryDark,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: p.line, width: 1.5),
          shape: const RoundedRectangleBorder(borderRadius: Z.r16),
          textStyle: const TextStyle(fontFamily: 'Tajawal', package: 'ui_kit', fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.primary, textStyle: const TextStyle(fontFamily: 'Tajawal', package: 'ui_kit', fontWeight: FontWeight.w700)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.primarySoft,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: 'Tajawal',
            package: 'ui_kit',
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? p.primaryDark : p.inkSoft,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.primaryDark : p.inkSoft)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.primarySoft,
        side: BorderSide(color: p.line),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(999))),
        labelStyle: TextStyle(fontFamily: 'Tajawal', package: 'ui_kit', fontWeight: FontWeight.w700, color: p.ink),
      ),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: p.ink, contentTextStyle: TextStyle(color: p.onInk)),
      dialogTheme: DialogThemeData(backgroundColor: p.surface, shape: const RoundedRectangleBorder(borderRadius: Z.r24)),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface, modalBackgroundColor: p.surface, shape: const RoundedRectangleBorder(borderRadius: Z.r24)),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(p.onPrimary),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary : p.line),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}
