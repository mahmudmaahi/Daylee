import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A soft, low-contrast vector scene painted behind a card — rolling hills,
/// a quiet sun and faint contour lines. Gives home cards depth and warmth
/// without flat blocks of colour. Pass a [variant] (0..n) so each card differs,
/// and a [tint] that harmonises with the card.
///
/// It is deliberately understated (low opacity) so content stays readable.
class SceneryBackdrop extends StatelessWidget {
  const SceneryBackdrop({
    super.key,
    required this.child,
    this.variant = 0,
    this.tint = const Color(0xFF6D9773),
    this.sun,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.opacity = 1,
  });

  final Widget child;
  final int variant;
  final Color tint;

  /// Optional sun colour; when null no sun is drawn.
  final Color? sun;
  final BorderRadius borderRadius;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: opacity,
              child: CustomPaint(
                painter: _SceneryPainter(variant: variant, tint: tint, sun: sun),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SceneryPainter extends CustomPainter {
  _SceneryPainter({required this.variant, required this.tint, this.sun});

  final int variant;
  final Color tint;
  final Color? sun;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    switch (variant % 3) {
      case 0:
        _hills(canvas, w, h);
        break;
      case 1:
        _contours(canvas, w, h);
        break;
      default:
        _waves(canvas, w, h);
    }
  }

  /// Layered rolling hills along the bottom, with an optional low sun.
  void _hills(Canvas canvas, double w, double h) {
    if (sun != null) {
      final c = Offset(w * 0.80, h * 0.30);
      final r = h * 0.30;
      canvas.drawCircle(
        c,
        r * 1.7,
        Paint()
          ..shader = RadialGradient(
            colors: [
              sun!.withValues(alpha: 0.42),
              sun!.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r * 1.7)),
      );
      // Crisp sun disc.
      canvas.drawCircle(c, r * 0.58, Paint()..color = sun!.withValues(alpha: 0.65));
    }

    final back = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(w * 0.30, h * 0.56, w * 0.58, h * 0.73)
      ..quadraticBezierTo(w * 0.82, h * 0.86, w, h * 0.68)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = tint.withValues(alpha: 0.22));

    final front = Path()
      ..moveTo(0, h * 0.96)
      ..quadraticBezierTo(w * 0.26, h * 0.76, w * 0.52, h * 0.92)
      ..quadraticBezierTo(w * 0.80, h * 1.08, w, h * 0.86)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = tint.withValues(alpha: 0.34));
    // Crisp ridge highlight along the front hill.
    final ridge = Path()
      ..moveTo(0, h * 0.96)
      ..quadraticBezierTo(w * 0.26, h * 0.76, w * 0.52, h * 0.92)
      ..quadraticBezierTo(w * 0.80, h * 1.08, w, h * 0.86);
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = tint.withValues(alpha: 0.45),
    );
  }

  /// Concentric contour arcs radiating from a corner.
  void _contours(Canvas canvas, double w, double h) {
    final center = Offset(w * 0.86, h * 0.92);
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(
        center,
        (w * 0.17) * i,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = tint.withValues(alpha: 0.26 - i * 0.02),
      );
    }
  }

  /// Gentle horizontal wave lines across the lower half.
  void _waves(Canvas canvas, double w, double h) {
    for (int i = 0; i < 3; i++) {
      final y = h * (0.60 + i * 0.15);
      final path = Path()..moveTo(0, y);
      for (double x = 0; x <= w; x += w / 6) {
        path.relativeQuadraticBezierTo(w / 12, math.sin(x) * 4 - 7, w / 6, 0);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = tint.withValues(alpha: 0.26 - i * 0.04),
      );
    }
  }

  @override
  bool shouldRepaint(_SceneryPainter old) =>
      old.variant != variant || old.tint != tint || old.sun != sun;
}
