import 'package:flutter/material.dart';

import 'tokens.dart';

// The official Zabbat logo. The letter is traced from IBM Plex SemiBold as a single path
// (M / L / Q / Z commands only), and the dot is a rounded rectangle. This path is generated from
// the SVG files in the design - do not edit it by hand.

const String _glyphD = 'M138.57 347L168.65 347L178.45 330.11L178.45 141.21L214.27 141.21L214.27 238.53L210.21 278.07L212.24 279.08Q231.16 257.79 251.61 249.01Q272.05 240.22 296.72 240.22Q334.57 240.22 354 260.83Q373.43 281.45 373.43 318.28Q373.43 356.46 352.65 373.87Q331.86 391.27 287.6 391.27L138.57 391.27ZM198.05 344.98L287.6 344.98Q317.67 347 330.17 340.75Q342.68 334.5 342.68 317.27Q342.68 300.71 332.88 292.6Q323.08 284.49 301.79 284.49L291.65 284.49Q276.78 284.49 265.63 286.01Q254.48 287.53 245.19 291.75Q235.89 295.98 228.12 303.58Q220.35 311.18 212.58 323.01Z';

// The dot: a rounded rectangle inside the same viewBox (512).
const Rect _dotRect = Rect.fromLTWH(255.9, 157.9, 60.9, 60.9);
const double _dotR = 9.8;

/// Understands the M / L / Q / Z commands (the ones the logo path uses).
Path _parse(String d, double s) {
  final p = Path();
  final tok = RegExp(r'[MLQZ]|-?\d*\.?\d+').allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  double nx() => double.parse(tok[i++]) * s;
  while (i < tok.length) {
    switch (tok[i++]) {
      case 'M':
        p.moveTo(nx(), nx());
      case 'L':
        p.lineTo(nx(), nx());
      case 'Q':
        final x1 = nx(), y1 = nx(), x2 = nx(), y2 = nx();
        p.quadraticBezierTo(x1, y1, x2, y2);
      case 'Z':
        p.close();
      default:
        break;
    }
  }
  return p;
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.glyphColor, this.dotColor, this.inset);
  final Color glyphColor;
  final Color dotColor;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width * inset / 512.0;
    final dx = (size.width - 512 * s) / 2;
    final dy = (size.height - 512 * s) / 2 + size.height * 0.02 * inset;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.drawPath(_parse(_glyphD, s), Paint()..color = glyphColor..isAntiAlias = true);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(_dotRect.left * s, _dotRect.top * s, _dotRect.width * s, _dotRect.height * s), Radius.circular(_dotR * s)),
      Paint()..color = dotColor..isAntiAlias = true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.glyphColor != glyphColor || old.dotColor != dotColor || old.inset != inset;
}

/// The Zabbat mark: a squircle tile plus the letter plus the dot.
/// [BrandMark.small] = the letter alone without the tile (below 28px).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.onDark = false, this.color}) : plate = true;

  const BrandMark.small({super.key, this.size = 24, this.color})
      : onDark = false,
        plate = false;

  final double size;
  final bool onDark;
  final bool plate;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    if (!plate) {
      return SizedBox(width: size, height: size, child: CustomPaint(painter: _MarkPainter(color ?? z.primary, z.accent, 1.0)));
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? const Color(0xFFFFF7F0) : z.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: size >= 40 ? z.shadow : null,
      ),
      child: CustomPaint(painter: _MarkPainter(onDark ? z.primary : z.onPrimary, z.accent, 0.66)),
    );
  }
}

/// The name "Zabbat" in Arabic.
class BrandWord extends StatelessWidget {
  const BrandWord({super.key, this.height = 26, this.onDark = false, this.color});
  final double height;
  final bool onDark;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Text(
      'ظبّط',
      style: TextStyle(
        fontFamily: 'Tajawal',
        package: 'ui_kit',
        fontSize: height,
        height: 1.05,
        fontWeight: FontWeight.w800,
        color: color ?? (onDark ? const Color(0xFFFFF7F0) : z.ink),
      ),
    );
  }
}

/// Mark plus name on one line. [latin] adds "Zabbat" under the Arabic name.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.markSize = 28, this.onDark = false, this.gap = 8, this.latin = false});
  final double markSize;
  final bool onDark;
  final double gap;
  final bool latin;

  @override
  Widget build(BuildContext context) {
    final word = BrandWord(height: markSize * 0.82, onDark: onDark);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize, onDark: onDark),
        SizedBox(width: gap),
        if (!latin)
          word
        else
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              word,
              SizedBox(height: markSize * 0.06),
              BrandWordLatin(height: markSize * 0.24, onDark: onDark),
            ],
          ),
      ],
    );
  }
}

/// The Latin name "Zabbat" - the secondary lockup that lives next to the Arabic name
/// (app stores, and an English version later). There is no second logo, just the same mark.
class BrandWordLatin extends StatelessWidget {
  const BrandWordLatin({super.key, this.height = 12, this.onDark = false, this.color});
  final double height;
  final bool onDark;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Text(
      'Zabbat',
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontFamily: 'Tajawal',
        package: 'ui_kit',
        fontSize: height,
        height: 1.1,
        fontWeight: FontWeight.w500,
        letterSpacing: height * 0.20,
        color: color ?? (onDark ? const Color(0xB3FFF7F0) : z.inkSoft),
      ),
    );
  }
}

/// The full lockup with both: the mark, "Zabbat" in Arabic under it, and "Zabbat" in Latin under that.
/// This is the one used on splash, auth screens and store assets.
class BrandSignature extends StatelessWidget {
  const BrandSignature({super.key, this.markSize = 88, this.onDark = false, this.showMark = true, this.latin = false});
  final double markSize;
  final bool onDark;
  final bool showMark;

  /// Latin never appears inside app screens. It belongs to the store listing and the "about" page only.
  final bool latin;

  @override
  Widget build(BuildContext context) {
    final word = markSize * 0.40;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showMark) BrandMark(size: markSize, onDark: onDark),
        SizedBox(height: markSize * 0.18),
        BrandWord(height: word, onDark: onDark),
        if (latin) ...[
          SizedBox(height: markSize * 0.08),
          BrandWordLatin(height: word * 0.32, onDark: onDark),
        ],
      ],
    );
  }
}
