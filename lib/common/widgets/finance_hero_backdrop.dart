import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Decorative sunrise motif for the finance "Left to spend" hero cards — a warm
/// gold sun rising over layered hills, echoing the DayLee sun-clock mark and the
/// "fresh cycle = a new day" idea. Painted on transparent, so it sits on top of
/// the card's own green gradient and under the content. Restrained on purpose:
/// the balance and numbers must stay perfectly legible.
class FinanceHeroBackdrop extends StatelessWidget {
  const FinanceHeroBackdrop({super.key, this.borderRadius});

  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(28),
      child: CustomPaint(painter: _FinanceHeroPainter(), size: Size.infinite),
    );
  }
}

class _FinanceHeroPainter extends CustomPainter {
  static const _sun = Color(0xFFE6A733);
  static const _sunCore = Color(0xFFF7D98A);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sun — upper right, clear of the balance text on the left.
    final sunC = Offset(w * 0.82, h * 0.30);
    final sunR = h * 0.17;

    // Soft glow.
    final glowR = sunR * 2.8;
    canvas.drawCircle(
      sunC,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [_sunCore.withValues(alpha: 0.38), _sunCore.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: sunC, radius: glowR)),
    );

    // A few gentle rays (upper fan only, short — never crosses the numbers).
    final rayPaint = Paint()
      ..color = _sunCore.withValues(alpha: 0.32)
      ..strokeWidth = math.max(1.5, h * 0.012)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i++) {
      final a = (-0.95 + i * 0.32) * math.pi; // upper arc around the sun
      final inner = sunR * 1.25;
      final outer = sunR * 1.75;
      canvas.drawLine(
        sunC + Offset(math.cos(a) * inner, math.sin(a) * inner),
        sunC + Offset(math.cos(a) * outer, math.sin(a) * outer),
        rayPaint,
      );
    }

    // Sun disc.
    canvas.drawCircle(
      sunC,
      sunR,
      Paint()
        ..shader = RadialGradient(colors: [_sunCore, _sun])
            .createShader(Rect.fromCircle(center: sunC, radius: sunR)),
    );

    // Layered hills along the bottom — tonal overlays so they read on any
    // green gradient (light or dark theme).
    final back = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.26, h * 0.66, w * 0.52, h * 0.76)
      ..quadraticBezierTo(w * 0.78, h * 0.86, w, h * 0.72)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(back, Paint()..color = Colors.white.withValues(alpha: 0.06));

    final front = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.9)
      ..quadraticBezierTo(w * 0.22, h * 0.82, w * 0.46, h * 0.9)
      ..quadraticBezierTo(w * 0.72, h * 0.99, w, h * 0.88)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(front, Paint()..color = Colors.black.withValues(alpha: 0.16));
    // Crisp ridge highlight on the front hill.
    final ridge = Path()
      ..moveTo(0, h * 0.9)
      ..quadraticBezierTo(w * 0.22, h * 0.82, w * 0.46, h * 0.9)
      ..quadraticBezierTo(w * 0.72, h * 0.99, w, h * 0.88);
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, h * 0.006)
        ..color = Colors.white.withValues(alpha: 0.10),
    );
  }

  @override
  bool shouldRepaint(_FinanceHeroPainter oldDelegate) => false;
}
