import 'package:flutter/material.dart';

/// A calm, illustrated mosque-at-dawn scene used as the prayer hero
/// background — teal sky, a warm rising sun, layered mountains, a domed
/// mosque silhouette and its reflection on still water. Painted (not an
/// image asset) so it stays crisp at any size and themes cleanly.
class MosqueScene extends StatelessWidget {
  const MosqueScene({super.key, this.borderRadius});

  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(26),
      child: CustomPaint(
        painter: _MosqueScenePainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _MosqueScenePainter extends CustomPainter {
  // Dawn teal palette.
  static const _skyTop = Color(0xFF3E8A9B);
  static const _skyBottom = Color(0xFF184F60);
  static const _sun = Color(0xFFF3B24E);
  static const _sunGlow = Color(0xFFF6CE86);
  static const _mtnFar = Color(0xFF2B6B7C);
  static const _mtnNear = Color(0xFF235C6D);
  static const _mosque = Color(0xFF123E4A);
  static const _mosqueSoft = Color(0xFF1B4E5C);
  static const _window = Color(0xFFF4CB78);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Sky.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_skyTop, _skyBottom],
        ).createShader(rect),
    );

    final waterY = h * 0.72;
    final sunCenter = Offset(w * 0.72, h * 0.34);
    final sunR = w * 0.12;

    // Sun glow.
    canvas.drawCircle(
      sunCenter,
      sunR * 2.6,
      Paint()
        ..shader = RadialGradient(
          colors: [_sunGlow.withValues(alpha: 0.55), _sunGlow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR * 2.6)),
    );
    // Sun.
    canvas.drawCircle(sunCenter, sunR, Paint()..color = _sun);

    // Birds (simple strokes) near the sun.
    final birdPaint = Paint()
      ..color = _mosque.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    void bird(double cx, double cy, double s) {
      final p = Path()
        ..moveTo(cx - s, cy)
        ..quadraticBezierTo(cx - s * 0.4, cy - s * 0.6, cx, cy)
        ..quadraticBezierTo(cx + s * 0.4, cy - s * 0.6, cx + s, cy);
      canvas.drawPath(p, birdPaint);
    }
    bird(w * 0.46, h * 0.26, 10);
    bird(w * 0.54, h * 0.20, 8);
    bird(w * 0.40, h * 0.33, 7);

    // Far mountains.
    final far = Path()..moveTo(0, waterY);
    far.lineTo(0, h * 0.5);
    far.quadraticBezierTo(w * 0.18, h * 0.33, w * 0.36, h * 0.47);
    far.quadraticBezierTo(w * 0.52, h * 0.58, w * 0.7, h * 0.44);
    far.quadraticBezierTo(w * 0.88, h * 0.33, w, h * 0.46);
    far.lineTo(w, waterY);
    far.close();
    canvas.drawPath(far, Paint()..color = _mtnFar.withValues(alpha: 0.9));

    // A faint distant mosque on the right.
    _distantMosque(canvas, Offset(w * 0.86, waterY), w * 0.055, h,
        _mosqueSoft.withValues(alpha: 0.75));

    // Near hill left.
    final near = Path()..moveTo(0, waterY);
    near.lineTo(0, h * 0.6);
    near.quadraticBezierTo(w * 0.1, h * 0.52, w * 0.24, h * 0.6);
    near.quadraticBezierTo(w * 0.3, h * 0.64, w * 0.34, waterY);
    near.close();
    canvas.drawPath(near, Paint()..color = _mtnNear);

    // Central mosque.
    final mosqueBaseY = waterY;
    _mainMosque(canvas, Offset(w * 0.40, mosqueBaseY), w, h);

    // Water.
    final waterRect = Rect.fromLTRB(0, waterY, w, h);
    canvas.drawRect(
      waterRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_skyBottom, const Color(0xFF0F3845)],
        ).createShader(waterRect),
    );
    // Sun reflection on water.
    canvas.drawRect(
      Rect.fromCenter(
          center: Offset(sunCenter.dx, (waterY + h) / 2),
          width: sunR * 1.4,
          height: h - waterY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_sun.withValues(alpha: 0.4), _sun.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTRB(0, waterY, w, h)),
    );
    // Water highlight streaks.
    final streak = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1.4;
    for (int i = 0; i < 4; i++) {
      final y = waterY + (h - waterY) * (0.2 + i * 0.2);
      canvas.drawLine(Offset(w * 0.1, y), Offset(w * 0.9, y), streak);
    }
  }

  void _distantMosque(Canvas canvas, Offset base, double scale, double h, Color color) {
    final p = Paint()..color = color;
    final bw = scale;
    final bh = h * 0.12;
    final body = Rect.fromLTWH(base.dx - bw / 2, base.dy - bh, bw, bh);
    canvas.drawRect(body, p);
    canvas.drawCircle(Offset(base.dx, base.dy - bh), bw * 0.55, p);
    // minaret
    canvas.drawRect(
        Rect.fromLTWH(base.dx + bw * 0.5, base.dy - bh * 1.5, bw * 0.22, bh * 1.5), p);
  }

  void _mainMosque(Canvas canvas, Offset base, double w, double h) {
    final cx = base.dx;
    final p = Paint()..color = _mosque;
    final softP = Paint()..color = _mosqueSoft;

    final bodyW = w * 0.34;
    final bodyH = h * 0.26;
    final bodyTop = base.dy - bodyH;
    // Main body.
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - bodyW / 2, bodyTop, bodyW, bodyH),
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
    );
    canvas.drawRRect(body, p);

    // Main dome.
    final domeR = bodyW * 0.3;
    final domeCenter = Offset(cx, bodyTop);
    canvas.drawCircle(domeCenter, domeR, p);
    canvas.drawRect(
        Rect.fromLTWH(cx - domeR, bodyTop - 1, domeR * 2, domeR), p);
    // Crescent on dome.
    _crescent(canvas, Offset(cx, bodyTop - domeR - h * 0.03), h * 0.016);

    // Side smaller domes.
    final sideR = domeR * 0.55;
    for (final sx in [cx - bodyW * 0.33, cx + bodyW * 0.33]) {
      canvas.drawCircle(Offset(sx, bodyTop + bodyH * 0.1), sideR, softP);
    }

    // Minarets flanking.
    final minW = bodyW * 0.1;
    final minH = bodyH * 1.35;
    for (final mx in [cx - bodyW * 0.56, cx + bodyW * 0.56]) {
      canvas.drawRect(
          Rect.fromLTWH(mx - minW / 2, base.dy - minH, minW, minH), p);
      canvas.drawCircle(Offset(mx, base.dy - minH), minW * 0.75, p);
      _crescent(canvas, Offset(mx, base.dy - minH - h * 0.02), h * 0.01);
    }

    // Glowing windows / arched door.
    final win = Paint()..color = _window.withValues(alpha: 0.9);
    final doorW = bodyW * 0.14;
    final doorH = bodyH * 0.45;
    final door = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - doorW / 2, base.dy - doorH, doorW, doorH),
      topLeft: Radius.circular(doorW / 2),
      topRight: Radius.circular(doorW / 2),
    );
    canvas.drawRRect(door, win);
    for (final wx in [cx - bodyW * 0.3, cx + bodyW * 0.3]) {
      final wW = bodyW * 0.09;
      final wH = bodyH * 0.3;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(wx - wW / 2, base.dy - wH - bodyH * 0.1, wW, wH),
          topLeft: Radius.circular(wW / 2),
          topRight: Radius.circular(wW / 2),
        ),
        win,
      );
    }
  }

  void _crescent(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = _window;
    final path = Path()
      ..addOval(Rect.fromCircle(center: c, radius: r))
      ..addOval(Rect.fromCircle(center: Offset(c.dx + r * 0.5, c.dy), radius: r))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_MosqueScenePainter oldDelegate) => false;
}
