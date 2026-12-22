import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// A playful, elastic rubber-band pull-to-refresh.
///
/// The whole page follows your finger as you pull (rubber-band), while a
/// gooey DayLee "sunrise" drop stretches down from the top edge. Past the
/// threshold it arms; on release it springs back and the sun spins while
/// refreshing. Reused across every scrolling screen for one consistent feel.
class ElasticRefresh extends StatelessWidget {
  const ElasticRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color = AppColors.primary,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomRefreshIndicator(
      onRefresh: onRefresh,
      offsetToArmed: 120,
      autoRebuild: false,
      builder: (context, child, controller) =>
          _ElasticIndicator(controller: controller, color: color, child: child),
      child: child,
    );
  }
}

class _ElasticIndicator extends StatefulWidget {
  const _ElasticIndicator({
    required this.controller,
    required this.color,
    required this.child,
  });

  final IndicatorController controller;
  final Color color;
  final Widget child;

  @override
  State<_ElasticIndicator> createState() => _ElasticIndicatorState();
}

class _ElasticIndicatorState extends State<_ElasticIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.controller, _spin]),
      builder: (context, _) {
        final c = widget.controller;
        // value: 0 at rest, 1 at armed threshold, >1 when over-pulled.
        final value = c.value;
        final drag = (value * 120).clamp(0.0, 168.0);
        final loading =
            c.isLoading || c.isComplete || c.isFinalizing;
        // Keep a little headroom open while the spinner runs.
        final headerHeight = loading ? math.max(drag, 72.0) : drag;

        return Stack(
          children: [
            if (headerHeight > 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: headerHeight,
                child: ClipRect(
                  child: CustomPaint(
                    painter: _ElasticPainter(
                      progress: value.clamp(0.0, 1.6),
                      armed: c.isArmed,
                      loading: loading,
                      spin: _spin.value,
                      color: widget.color,
                    ),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, headerHeight),
              child: widget.child,
            ),
          ],
        );
      },
    );
  }
}

class _ElasticPainter extends CustomPainter {
  _ElasticPainter({
    required this.progress,
    required this.armed,
    required this.loading,
    required this.spin,
    required this.color,
  });

  final double progress; // 0..1.6
  final bool armed;
  final bool loading;
  final double spin; // 0..1 continuous
  final Color color;

  static const Color _cream = AppColors.onHero;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= 0) return;
    final p = progress.clamp(0.0, 1.6);
    final cx = size.width / 2;
    final fill = Paint()
      ..color = color
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final r = _lerp(13, 19, (p).clamp(0.0, 1.0)) +
        (p > 1 ? (p - 1) * 2 : 0); // ball swells a touch on over-pull
    final ballY = size.height - r - 10;
    // Neck narrows as you pull further — the gooey rubber-band.
    final topHalf = _lerp(r, 4.5, p.clamp(0.0, 1.0));

    if (ballY > 2) {
      final neck = Path()
        ..moveTo(cx - topHalf, 0)
        ..quadraticBezierTo(cx - r, ballY * 0.5, cx - r, ballY)
        ..quadraticBezierTo(cx - r, ballY + r, cx, ballY + r)
        ..quadraticBezierTo(cx + r, ballY + r, cx + r, ballY)
        ..quadraticBezierTo(cx + r, ballY * 0.5, cx + topHalf, 0)
        ..close();
      canvas.drawPath(neck, fill);
    }
    canvas.drawCircle(Offset(cx, ballY), r, fill);

    final center = Offset(cx, ballY);
    if (loading) {
      // Spinning cream arc while refreshing.
      final arcPaint = Paint()
        ..color = _cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      final start = spin * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * 0.52),
        start,
        math.pi * 1.45,
        false,
        arcPaint,
      );
    } else {
      // Rising sun: a cream dot with rays that grow as you pull — the logo motif.
      final sunR = r * 0.4;
      canvas.drawCircle(center, sunR, Paint()..color = _cream);
      final rayPaint = Paint()
        ..color = _cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final rayLen = _lerp(0, r * 0.42, p.clamp(0.0, 1.0));
      if (rayLen > 0.5) {
        for (int i = 0; i < 8; i++) {
          final a = (i / 8) * 2 * math.pi + spin * 0.6;
          final inner = sunR + 2.5;
          final outer = inner + rayLen;
          canvas.drawLine(
            center + Offset(math.cos(a) * inner, math.sin(a) * inner),
            center + Offset(math.cos(a) * outer, math.sin(a) * outer),
            rayPaint,
          );
        }
      }
    }
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(_ElasticPainter old) =>
      old.progress != progress ||
      old.armed != armed ||
      old.loading != loading ||
      old.spin != spin ||
      old.color != color;
}
