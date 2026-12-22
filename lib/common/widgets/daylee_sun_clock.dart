import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The DayLee "sunrise clock" mark — a rounded green tile holding a cream
/// clock face, with a golden sun rising over green hills. Matches the app
/// logo (a day, timed).
///
/// [progress] 0..1 plays the intro: the tile settles, the clock hands sweep
/// several turns and come to rest at [time], and meanwhile the sun rises
/// from the bottom. At 1 it is the static logo showing the real time.
///
/// When [live] is true the hands follow the wall clock (ticking every 20s),
/// like the Samsung clock icon — so the in-app mark always shows the real time.
class DayleeSunClock extends StatefulWidget {
  const DayleeSunClock({
    super.key,
    this.size = 128,
    this.progress = 1,
    this.time,
    this.tile = true,
    this.live = false,
  });

  final double size;
  final double progress;
  final DateTime? time;
  final bool tile;
  final bool live;

  @override
  State<DayleeSunClock> createState() => _DayleeSunClockState();
}

class _DayleeSunClockState extends State<DayleeSunClock> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.live) {
      _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = widget.time ?? (widget.live ? _now : DateTime.now());
    return CustomPaint(
      size: Size.square(widget.size),
      painter: _SunClockPainter(
        widget.progress.clamp(0.0, 1.0),
        time,
        widget.tile,
      ),
    );
  }
}

class _SunClockPainter extends CustomPainter {
  _SunClockPainter(this.t, this.time, this.tile);

  final double t;
  final DateTime time;
  final bool tile;

  // Logo palette — deep forest green + sage hills + gold sun on cream.
  static const _tileTop = Color(0xFF17543C);
  static const _tileBottom = Color(0xFF0B3627);
  static const _cream = Color(0xFFF5EFE1);
  static const _ink = Color(0xFF123A2A);
  static const _sun = Color(0xFFE6A733);
  static const _sunCore = Color(0xFFF3C978);
  static const _hillFront = Color(0xFF2F6A4C);
  static const _hillBack = Color(0xFF5B9A74);

  static double _seg(double t, double a, double b,
          [Curve c = Curves.easeOutCubic]) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;

    // ── Tile ──────────────────────────────────────────────
    if (tile) {
      final rect = Offset.zero & size;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(s * 0.24)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_tileTop, _tileBottom],
          ).createShader(rect),
      );
    }

    final cc = Offset(s * 0.5, s * 0.47);
    final cr = s * 0.33;

    // ── Clock face ────────────────────────────────────────
    final faceAppear = _seg(t, 0.08, 0.30);
    if (faceAppear <= 0) return;
    canvas.drawCircle(
      cc,
      cr,
      Paint()..color = _cream.withValues(alpha: faceAppear),
    );

    // Sun + hills live inside the face.
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: cc, radius: cr)));

    // Sun rising from the bottom.
    final rise = _seg(t, 0.30, 0.9, Curves.easeOutCubic);
    final sunR = cr * 0.46;
    // Sun peeks above the hills — bold, but its rays stay in the lower fan so
    // they never cross the clock hands.
    final sunY = _lerp(cc.dy + cr * 1.25, cc.dy + cr * 0.56, rise);
    final sunCenter = Offset(cc.dx, sunY);
    // Soft sunrise glow instead of linear rays, so nothing overlaps the hands.
    if (rise > 0.05) {
      final glowR = sunR * 1.9;
      canvas.drawCircle(
        sunCenter,
        glowR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _sun.withValues(alpha: 0.42 * rise),
              _sun.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: sunCenter, radius: glowR)),
      );
      // A full sunburst of rays. The hills cover the lower rays and the hands
      // sit on top of the upper ones, so the burst reads cleanly without
      // fighting the clock.
      final rayPaint = Paint()
        ..color = _sun.withValues(alpha: 0.85 * rise)
        ..strokeWidth = s * 0.014
        ..strokeCap = StrokeCap.round;
      final rayLen = sunR * 0.55;
      for (int i = 0; i < 12; i++) {
        final a = (i / 12) * 2 * math.pi;
        final inner = sunR + s * 0.025;
        canvas.drawLine(
          sunCenter + Offset(math.cos(a) * inner, math.sin(a) * inner),
          sunCenter +
              Offset(math.cos(a) * (inner + rayLen), math.sin(a) * (inner + rayLen)),
          rayPaint,
        );
      }
    }
    canvas.drawCircle(
      sunCenter,
      sunR,
      Paint()
        ..shader = RadialGradient(
          colors: [_sunCore, _sun],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR)),
    );

    // Hills (drawn over the sun so it peeks above them).
    final backHill = Path()
      ..moveTo(cc.dx - cr * 1.2, cc.dy + cr * 0.55)
      ..quadraticBezierTo(
          cc.dx - cr * 0.1, cc.dy + cr * 0.1, cc.dx + cr * 0.5, cc.dy + cr * 0.5)
      ..quadraticBezierTo(
          cc.dx + cr * 0.9, cc.dy + cr * 0.75, cc.dx + cr * 1.2, cc.dy + cr * 0.55)
      ..lineTo(cc.dx + cr * 1.2, cc.dy + cr * 1.3)
      ..lineTo(cc.dx - cr * 1.2, cc.dy + cr * 1.3)
      ..close();
    canvas.drawPath(backHill, Paint()..color = _hillBack);

    final frontHill = Path()
      ..moveTo(cc.dx - cr * 1.2, cc.dy + cr * 0.78)
      ..quadraticBezierTo(
          cc.dx - cr * 0.35, cc.dy + cr * 0.5, cc.dx + cr * 0.3, cc.dy + cr * 0.8)
      ..quadraticBezierTo(
          cc.dx + cr * 0.8, cc.dy + cr * 1.0, cc.dx + cr * 1.2, cc.dy + cr * 0.82)
      ..lineTo(cc.dx + cr * 1.2, cc.dy + cr * 1.3)
      ..lineTo(cc.dx - cr * 1.2, cc.dy + cr * 1.3)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = _hillFront);
    // Crisp ridge highlight for definition.
    final ridge = Path()
      ..moveTo(cc.dx - cr * 1.2, cc.dy + cr * 0.78)
      ..quadraticBezierTo(
          cc.dx - cr * 0.35, cc.dy + cr * 0.5, cc.dx + cr * 0.3, cc.dy + cr * 0.8)
      ..quadraticBezierTo(
          cc.dx + cr * 0.8, cc.dy + cr * 1.0, cc.dx + cr * 1.2, cc.dy + cr * 0.82);
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..color = _hillBack.withValues(alpha: 0.9),
    );
    canvas.restore();

    // ── Tick marks ────────────────────────────────────────
    for (int i = 0; i < 12; i++) {
      final pop = _seg(t, 0.2 + (i % 6) * 0.015, 0.5);
      if (pop <= 0) continue;
      final cardinal = i % 3 == 0;
      final a = i * 30 * math.pi / 180;
      final dir = Offset(math.sin(a), -math.cos(a));
      final outer = cr * 0.9;
      final inner = outer - cr * (cardinal ? 0.16 : 0.09);
      canvas.drawLine(
        cc + dir * inner,
        cc + dir * outer,
        Paint()
          ..color = _ink.withValues(alpha: 0.85 * pop)
          ..strokeWidth = s * (cardinal ? 0.016 : 0.011)
          ..strokeCap = StrokeCap.round,
      );
    }

    // ── Hands (sweep several turns, settle at [time]) ─────
    final handsFade = _seg(t, 0.14, 0.34);
    if (handsFade > 0) {
      final spin = _seg(t, 0.14, 1.0, Curves.easeOutQuart);
      final minuteTarget = (time.minute * 6 + time.second * 0.1);
      final hourTarget = ((time.hour % 12) * 30 + time.minute * 0.5);
      // A small sweep that settles onto the real time — not several dizzy turns.
      final minuteAngle = (spin * 240 + minuteTarget) * math.pi / 180;
      final hourAngle = (spin * 120 + hourTarget) * math.pi / 180;

      void hand(double angle, double length, double width, Color color) {
        final dir = Offset(math.sin(angle), -math.cos(angle));
        canvas.drawLine(
          cc - dir * (cr * 0.06),
          cc + dir * length,
          Paint()
            ..color = color.withValues(alpha: handsFade)
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round,
        );
      }

      hand(hourAngle, cr * 0.44, s * 0.028, _ink);
      hand(minuteAngle, cr * 0.64, s * 0.020, _ink);
      canvas.drawCircle(
        cc,
        s * 0.022,
        Paint()..color = _sun.withValues(alpha: handsFade),
      );
    }
  }

  double _lerp(double a, double b, double x) => a + (b - a) * x;

  @override
  bool shouldRepaint(_SunClockPainter old) =>
      old.t != t || old.tile != tile || old.time != time;
}
