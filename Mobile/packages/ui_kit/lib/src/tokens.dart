import 'package:flutter/material.dart';

/// Zabbat colours and sizes.
///
/// [Z] = the light palette (const, and all the old code still runs against it as is).
/// [Zd] = the dark palette.
/// [Palette] = an interface that reads from the right palette for the theme, taken from `context.z`.
class Z {
  static const primary = Color(0xFFC4552F);
  static const primaryDark = Color(0xFFA34524);
  static const primarySoft = Color(0xFFF7E4DA);
  static const accent = Color(0xFFE8A33D);
  static const accentSoft = Color(0xFFFBEDD3);
  static const bg = Color(0xFFF6EFE6);
  static const surface = Color(0xFFFFFBF6);
  static const ink = Color(0xFF221A15);
  static const inkSoft = Color(0xFF7A6252);
  static const line = Color(0xFFEADFD2);
  static const danger = Color(0xFFC0392F);
  static const dangerSoft = Color(0xFFFBE6E3);
  static const info = Color(0xFF2F6FA8);
  static const infoSoft = Color(0xFFE4EEF7);

  static const gradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFC4552F), Color(0xFF7B2F17)],
  );

  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r16 = BorderRadius.all(Radius.circular(16));
  static const r24 = BorderRadius.all(Radius.circular(24));

  static const shadow = [BoxShadow(color: Color(0x1F5A2E17), blurRadius: 18, offset: Offset(0, 6))];

  /// A colour and an icon per trade. Any new trade gets the default shape until we define one for it.
  static ({IconData icon, Color color}) trade(String name) => switch (name) {
        'كهربا' => (icon: Icons.bolt_rounded, color: const Color(0xFFF2A100)),
        'سباكة' => (icon: Icons.water_drop_rounded, color: const Color(0xFF2F8FD8)),
        'نجارة' => (icon: Icons.carpenter_rounded, color: const Color(0xFFB4713B)),
        'تكييف' => (icon: Icons.ac_unit_rounded, color: const Color(0xFF16A6C9)),
        'دهانات' => (icon: Icons.format_paint_rounded, color: const Color(0xFF8E5BD6)),
        _ => (icon: Icons.handyman_rounded, color: primary),
      };
}

/// The dark palette - warm (not an inverted light one): near-black background, surfaces lifted by colour
/// and borders, and the clay lightened a little so it is not dark on dark.
class Zd {
  static const primary = Color(0xFFE87A48);
  static const primaryDark = Color(0xFFF29A72);
  static const primarySoft = Color(0xFF40251A);
  static const accent = Color(0xFFF0B457);
  static const accentSoft = Color(0xFF3B2C17);
  static const bg = Color(0xFF1B1715);
  static const surface = Color(0xFF302825);
  static const ink = Color(0xFFE2D5C7);
  static const inkSoft = Color(0xFFAE9B8B);
  static const line = Color(0xFF50423A);
  static const danger = Color(0xFFF2726F);
  static const dangerSoft = Color(0xFF3A1D1B);
  static const info = Color(0xFF7FB6E8);
  static const infoSoft = Color(0xFF1C2C3A);

  static const gradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFB4552F), Color(0xFF3A2118)],
  );

  static const r12 = Z.r12;
  static const r16 = Z.r16;
  static const r24 = Z.r24;

  static const shadow = [BoxShadow(color: Color(0x401A0E08), blurRadius: 20, offset: Offset(0, 8))];

  static ({IconData icon, Color color}) trade(String name) => switch (name) {
        'كهربا' => (icon: Icons.bolt_rounded, color: const Color(0xFFF2A100)),
        'سباكة' => (icon: Icons.water_drop_rounded, color: const Color(0xFF2F8FD8)),
        'نجارة' => (icon: Icons.carpenter_rounded, color: const Color(0xFFB4713B)),
        'تكييف' => (icon: Icons.ac_unit_rounded, color: const Color(0xFF16A6C9)),
        'دهانات' => (icon: Icons.format_paint_rounded, color: const Color(0xFF8E5BD6)),
        _ => (icon: Icons.handyman_rounded, color: primary),
      };
}

/// The active palette. All getters so it can switch with the theme without the code knowing.
class Palette {
  const Palette(this.brightness);

  final Brightness brightness;

  bool get isDark => brightness == Brightness.dark;

  Color get primary => isDark ? Zd.primary : Z.primary;
  Color get primaryDark => isDark ? Zd.primaryDark : Z.primaryDark;
  Color get primarySoft => isDark ? Zd.primarySoft : Z.primarySoft;
  Color get accent => isDark ? Zd.accent : Z.accent;
  Color get accentSoft => isDark ? Zd.accentSoft : Z.accentSoft;
  Color get bg => isDark ? Zd.bg : Z.bg;
  Color get surface => isDark ? Zd.surface : Z.surface;
  Color get ink => isDark ? Zd.ink : Z.ink;
  Color get inkSoft => isDark ? Zd.inkSoft : Z.inkSoft;
  Color get line => isDark ? Zd.line : Z.line;
  Color get danger => isDark ? Zd.danger : Z.danger;
  Color get dangerSoft => isDark ? Zd.dangerSoft : Z.dangerSoft;
  Color get info => isDark ? Zd.info : Z.info;
  Color get infoSoft => isDark ? Zd.infoSoft : Z.infoSoft;
  LinearGradient get gradient => isDark ? Zd.gradient : Z.gradient;
  List<BoxShadow> get shadow => isDark ? Zd.shadow : Z.shadow;

  BorderRadius get r12 => Z.r12;
  BorderRadius get r16 => Z.r16;
  BorderRadius get r24 => Z.r24;

  /// Text on top of a filled [primary].
  Color get onPrimary => isDark ? const Color(0xFF1A120E) : Colors.white;

  /// Text and icons on top of the warm [gradient] header. The gradient stays dark in both themes.
  Color get onHeader => Colors.white;

  /// The circle behind a name initial or a trade icon. White reads as a hole in the dark header.
  Color get avatarBg => isDark ? surface : Colors.white;

  /// Text on top of an [ink] background (snack bar and tooltips).
  Color get onInk => isDark ? const Color(0xFF1A120E) : Colors.white;

  ({IconData icon, Color color}) trade(String name) => isDark ? Zd.trade(name) : Z.trade(name);
}

/// `context.z` - the right palette for the current theme.
extension ZPalette on BuildContext {
  Palette get z => Palette(Theme.of(this).brightness);
}
