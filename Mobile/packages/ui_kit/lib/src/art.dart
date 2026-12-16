import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';

enum ArtKind { house, technician, stars }

/// Code-drawn graphics (no images) for the onboarding screens.
class HeroArt extends StatelessWidget {
  const HeroArt(this.kind, {super.key, this.size = 260});
  final ArtKind kind;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _ArtPainter(kind)));
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.kind);
  final ArtKind kind;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    Paint fill(Color c) => Paint()..color = c;
    // Soft circular backdrop
    canvas.drawCircle(Offset(w / 2, w / 2), w * .46, fill(Z.primarySoft));
    canvas.drawCircle(Offset(w * .2, w * .22), w * .05, fill(Z.accentSoft));
    canvas.drawCircle(Offset(w * .84, w * .3), w * .035, fill(Z.accentSoft));
    switch (kind) {
      case ArtKind.house:
        _house(canvas, w);
      case ArtKind.technician:
        _technician(canvas, w);
      case ArtKind.stars:
        _stars(canvas, w);
    }
  }

  void _house(Canvas c, double w) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * .26, w * .46, w * .48, w * .32), Radius.circular(w * .03));
    c.drawRRect(body, Paint()..color = Colors.white);
    c.drawRRect(body, Paint()..color = Z.line..style = PaintingStyle.stroke..strokeWidth = 2);
    final roof = Path()
      ..moveTo(w * .2, w * .48)
      ..lineTo(w * .5, w * .24)
      ..lineTo(w * .8, w * .48)
      ..close();
    c.drawPath(roof, Paint()..color = Z.primary);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .44, w * .6, w * .12, w * .18), Radius.circular(w * .02)), Paint()..color = Z.primaryDark);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .31, w * .53, w * .09, w * .09), Radius.circular(w * .015)), Paint()..color = Z.infoSoft);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .6, w * .53, w * .09, w * .09), Radius.circular(w * .015)), Paint()..color = Z.infoSoft);
    // Electric spark
    final bolt = Path()
      ..moveTo(w * .54, w * .3)
      ..lineTo(w * .47, w * .41)
      ..lineTo(w * .52, w * .41)
      ..lineTo(w * .48, w * .5)
      ..lineTo(w * .58, w * .37)
      ..lineTo(w * .52, w * .37)
      ..close();
    c.drawPath(bolt, Paint()..color = Z.accent);
    // Wrench
    _wrench(c, Offset(w * .8, w * .72), w * .16, math.pi / 4);
  }

  void _wrench(Canvas c, Offset o, double len, double angle) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(angle);
    final p = Paint()..color = Z.primaryDark..strokeWidth = len * .22..strokeCap = StrokeCap.round;
    c.drawLine(Offset(0, -len / 2), Offset(0, len / 2), p);
    c.drawCircle(Offset(0, -len / 2), len * .2, Paint()..color = Z.primaryDark);
    c.drawCircle(Offset(0, -len / 2 - len * .02), len * .08, Paint()..color = Z.primarySoft);
    c.restore();
  }

  void _technician(Canvas c, double w) {
    // Location pin
    final pin = Path()
      ..moveTo(w * .5, w * .78)
      ..cubicTo(w * .22, w * .52, w * .3, w * .24, w * .5, w * .24)
      ..cubicTo(w * .7, w * .24, w * .78, w * .52, w * .5, w * .78)
      ..close();
    c.drawPath(pin, Paint()..color = Z.primary);
    c.drawCircle(Offset(w * .5, w * .44), w * .13, Paint()..color = Colors.white);
    // Simple person
    c.drawCircle(Offset(w * .5, w * .41), w * .045, Paint()..color = Z.primaryDark);
    c.drawArc(Rect.fromCenter(center: Offset(w * .5, w * .5), width: w * .13, height: w * .1), math.pi, math.pi, true, Paint()..color = Z.primaryDark);
    // Map / road
    final road = Path()
      ..moveTo(w * .16, w * .84)
      ..quadraticBezierTo(w * .4, w * .72, w * .5, w * .8)
      ..quadraticBezierTo(w * .66, w * .9, w * .86, w * .78);
    c.drawPath(road, Paint()..color = Z.accent..style = PaintingStyle.stroke..strokeWidth = w * .02..strokeCap = StrokeCap.round);
    c.drawCircle(Offset(w * .5, w * .8), w * .025, Paint()..color = Z.primaryDark);
  }

  void _stars(Canvas c, double w) {
    final card = RRect.fromRectAndRadius(Rect.fromLTWH(w * .22, w * .3, w * .56, w * .42), Radius.circular(w * .05));
    c.drawRRect(card, Paint()..color = Colors.white);
    c.drawRRect(card, Paint()..color = Z.line..style = PaintingStyle.stroke..strokeWidth = 2);
    for (var i = 0; i < 5; i++) {
      _star(c, Offset(w * (.31 + i * .095), w * .43), w * .042, Z.accent);
    }
    final l = Paint()..color = Z.line..strokeWidth = w * .02..strokeCap = StrokeCap.round;
    c.drawLine(Offset(w * .3, w * .55), Offset(w * .7, w * .55), l);
    c.drawLine(Offset(w * .3, w * .62), Offset(w * .6, w * .62), l);
    c.drawCircle(Offset(w * .74, w * .7), w * .08, Paint()..color = Z.primary);
    final check = Path()
      ..moveTo(w * .705, w * .7)
      ..lineTo(w * .73, w * .725)
      ..lineTo(w * .775, w * .675);
    c.drawPath(check, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = w * .02..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }

  void _star(Canvas c, Offset o, double r, Color col) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * .45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(o.dx + rad * math.cos(a), o.dy + rad * math.sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    c.drawPath(p, Paint()..color = col);
  }

  @override
  bool shouldRepaint(covariant _ArtPainter old) => old.kind != kind;
}
