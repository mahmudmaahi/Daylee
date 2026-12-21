import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The DayLee mark: a 24-hour ring with an arrow (a whole day, going round)
/// on a green tile. [progress] 0..1 plays the intro: the arrow ring draws
/// itself clockwise, the four clock dots pop in and the "24" is written.
/// At 1 it matches the launcher icon.
class DayLeeMark extends StatelessWidget {
  const DayLeeMark({super.key, this.size = 120, this.progress = 1, this.tile = true});

  final double size;
  final double progress;

  /// Draw the green rounded tile behind the mark.
  final bool tile;

  static const Color green = Color(0xFF22C57E);
  static const Color emerald = Color(0xFF047857);
  static const Color lime = Color(0xFFD9F99D);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(progress.clamp(0.0, 1.0), tile),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.t, this.tile);

  final double t;
  final bool tile;

  static double _seg(double t, double a, double b, [Curve c = Curves.easeOutCubic]) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 1024;
    canvas.save();
    canvas.scale(k);

    if (tile) {
      final rect = const Rect.fromLTWH(0, 0, 1024, 1024);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(225)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [DayLeeMark.green, DayLeeMark.emerald],
            stops: [0.0, 1.0],
          ).createShader(rect),
      );
    }

    const c = Offset(512, 512);
    const r = 320.0;
    const thick = 70.0;
    final ring = Paint()..color = DayLeeMark.lime;

    Offset pt(double deg, [double rad = r]) {
      final a = deg * math.pi / 180;
      return c + Offset(math.cos(a), math.sin(a)) * rad;
    }

    Path band(double a0, double a1) {
      final path = Path();
      const steps = 60;
      for (var i = 0; i <= steps; i++) {
        final o = pt(a0 + (a1 - a0) * i / steps, r + thick / 2);
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      for (var i = steps; i >= 0; i--) {
        final o = pt(a0 + (a1 - a0) * i / steps, r - thick / 2);
        path.lineTo(o.dx, o.dy);
      }
      return path..close();
    }

    // Solid arc sweeps clockwise from the lower right to the top.
    final p = _seg(t, 0.0, 0.55, Curves.easeInOutCubic);
    // Draw from the tip back so the arc "grows" towards the arrow: the arc
    // starts at 50deg and its leading edge advances to 262deg.
    final lead = 50 + (262 - 50) * p;
    if (p > 0.01) canvas.drawPath(band(50, lead), ring);

    // Arrow head appears as the arc arrives.
    final head = _seg(t, 0.45, 0.62, Curves.easeOutBack);
    if (head > 0) {
      final base = pt(262);
      final tip = pt(262 + 34 * head);
      final n = Offset(math.cos(262 * math.pi / 180), math.sin(262 * math.pi / 180));
      final tri = Path()
        ..moveTo(base.dx + n.dx * 82, base.dy + n.dy * 82)
        ..lineTo(base.dx - n.dx * 82, base.dy - n.dy * 82)
        ..lineTo(tip.dx, tip.dy)
        ..close();
      canvas.drawPath(tri, ring);
    }

    // Dashes pop in one after another, like time ticking on.
    const dashes = [302.0, 326.0, 350.0, 12.0, 36.0];
    for (var i = 0; i < dashes.length; i++) {
      final s = _seg(t, 0.55 + i * 0.07, 0.72 + i * 0.07);
      if (s <= 0) continue;
      canvas.drawPath(band(dashes[i] - 7 * s, dashes[i] + 7 * s), ring);
    }

    // "24"
    final f = _seg(t, 0.2, 0.55);
    if (f > 0) {
      final tp = TextPainter(
        text: TextSpan(
          text: '24',
          style: TextStyle(
            color: Colors.white.withValues(alpha: f),
            fontSize: 270 * (0.85 + 0.15 * f),
            fontWeight: FontWeight.w800,
            height: 1,
            letterSpacing: -4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy + 4 - tp.height / 2));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.t != t || old.tile != tile;
}
