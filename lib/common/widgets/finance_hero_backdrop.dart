import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animated "cashflow" motif for the finance "Left to spend" hero cards — a soft
/// gold trend line with a translucent area fill and a glowing marker that
/// travels along it, plus a faint grid. Painted on transparent, so it sits on
/// top of the card's own green gradient and under the content. Restrained on
/// purpose: the balance and numbers must stay perfectly legible, so the graph
/// lives in the lower half of the card.
class FinanceHeroBackdrop extends StatefulWidget {
  const FinanceHeroBackdrop({super.key, this.borderRadius});

  final BorderRadius? borderRadius;

  @override
  State<FinanceHeroBackdrop> createState() => _FinanceHeroBackdropState();
}

class _FinanceHeroBackdropState extends State<FinanceHeroBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: widget.borderRadius ?? BorderRadius.circular(28),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _CashflowPainter(_c.value), size: Size.infinite),
      ),
    );
  }
}

class _CashflowPainter extends CustomPainter {
  _CashflowPainter(this.t);

  /// 0..1 loop phase.
  final double t;

  static const _gold = Color(0xFFE6A733);
  static const _goldCore = Color(0xFFF7D98A);

  // The graph occupies the lower half so the balance (top-left) stays clear.
  static const _topFrac = 0.42;
  static const _bottomFrac = 0.96;

  /// Value 0..1 (0 = low, 1 = high) of the trend at normalised x [u].
  double _value(double u) {
    final base = 0.28 + 0.46 * u; // gentle upward trend
    final wobble = 0.075 * math.sin(u * math.pi * 3.0 + t * 2 * math.pi) +
        0.045 * math.sin(u * math.pi * 6.0 - t * 2 * math.pi * 0.7);
    return (base + wobble).clamp(0.05, 0.98);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final top = h * _topFrac;
    final bottom = h * _bottomFrac;
    double yAt(double v) => bottom - v * (bottom - top);

    // ── Faint grid ────────────────────────────────────────────
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = top + (bottom - top) * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }
    for (var i = 1; i <= 5; i++) {
      final x = w * i / 6;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), grid);
    }

    // ── Sample the curve ──────────────────────────────────────
    const n = 72;
    final pts = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      pts.add(Offset(u * w, yAt(_value(u))));
    }

    // Area fill under the line.
    final area = Path()..moveTo(0, bottom);
    for (final p in pts) {
      area.lineTo(p.dx, p.dy);
    }
    area
      ..lineTo(w, bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _gold.withValues(alpha: 0.26),
            _gold.withValues(alpha: 0.04),
            _gold.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(Rect.fromLTRB(0, top, w, bottom)),
    );

    // The trend line itself.
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, h * 0.012)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = _goldCore.withValues(alpha: 0.9),
    );

    // ── Travelling marker ─────────────────────────────────────
    final idx = (t * n).floor().clamp(0, n);
    final m = pts[idx];
    // Glow.
    canvas.drawCircle(
      m,
      h * 0.09,
      Paint()
        ..shader = RadialGradient(
          colors: [_goldCore.withValues(alpha: 0.5), _goldCore.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: m, radius: h * 0.09)),
    );
    // Vertical guide from the marker down to the baseline.
    canvas.drawLine(
      Offset(m.dx, m.dy),
      Offset(m.dx, bottom),
      Paint()
        ..color = _goldCore.withValues(alpha: 0.18)
        ..strokeWidth = 1.5,
    );
    // Core dot.
    canvas.drawCircle(m, math.max(3, h * 0.018), Paint()..color = _goldCore);
    canvas.drawCircle(
      m,
      math.max(3, h * 0.018),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_CashflowPainter old) => old.t != t;
}
