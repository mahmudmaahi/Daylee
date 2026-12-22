import 'package:flutter/material.dart';

import '../../../data/services/prayer_times_service.dart';

/// The time-of-day phase a prayer belongs to. Each prayer gets its own sky,
/// light and celestial body so the hero/cards feel like the real moment.
enum PrayerPhase { dawn, day, afternoon, sunset, night }

PrayerPhase prayerPhaseForKey(PrayerKey key) {
  switch (key) {
    case PrayerKey.fajr:
    case PrayerKey.sunrise:
      return PrayerPhase.dawn;
    case PrayerKey.dhuhr:
      return PrayerPhase.day;
    case PrayerKey.asr:
      return PrayerPhase.afternoon;
    case PrayerKey.maghrib:
    case PrayerKey.sunset:
      return PrayerPhase.sunset;
    case PrayerKey.isha:
      return PrayerPhase.night;
  }
}

enum _Body { sun, crescent, moon }

/// Full palette + light setup for one phase.
class _Scene {
  const _Scene({
    required this.sky,
    this.skyStops,
    required this.body,
    required this.bodyPos,
    required this.bodyR,
    required this.bodyColor,
    required this.bodyCore,
    required this.glow,
    required this.stars,
    required this.mtnFar,
    required this.mtnNear,
    required this.mosque,
    required this.mosqueSoft,
    required this.window,
    required this.waterBottom,
  });

  final List<Color> sky;
  final List<double>? skyStops;
  final _Body body;
  final Offset bodyPos; // relative (0..1) within the scene
  final double bodyR; // relative to width
  final Color bodyColor;
  final Color bodyCore;
  final Color glow;
  final bool stars;
  final Color mtnFar;
  final Color mtnNear;
  final Color mosque;
  final Color mosqueSoft;
  final Color window;
  final Color waterBottom;
}

_Scene _sceneFor(PrayerPhase phase) {
  switch (phase) {
    case PrayerPhase.dawn: // Fajr — pre-dawn, first warm light, crescent + stars
      return const _Scene(
        sky: [Color(0xFF17213F), Color(0xFF3D3B63), Color(0xFFBE7E7A)],
        skyStops: [0.0, 0.52, 1.0],
        body: _Body.crescent,
        bodyPos: Offset(0.26, 0.24),
        bodyR: 0.085,
        bodyColor: Color(0xFFEFE8D4),
        bodyCore: Color(0xFFFFFDF4),
        glow: Color(0xFFBFA7C9),
        stars: true,
        mtnFar: Color(0xFF34406A),
        mtnNear: Color(0xFF232A4D),
        mosque: Color(0xFF141B36),
        mosqueSoft: Color(0xFF222A4E),
        window: Color(0xFFF4CB78),
        waterBottom: Color(0xFF0F1630),
      );
    case PrayerPhase.day: // Dhuhr — bright midday sun, clear sky
      return const _Scene(
        sky: [Color(0xFF2E83C4), Color(0xFF7FC0E3), Color(0xFFCDE9F4)],
        skyStops: [0.0, 0.6, 1.0],
        body: _Body.sun,
        bodyPos: Offset(0.74, 0.24),
        bodyR: 0.13,
        bodyColor: Color(0xFFFFC64B),
        bodyCore: Color(0xFFFFF0B8),
        glow: Color(0xFFFFE08A),
        stars: false,
        mtnFar: Color(0xFF59A6BE),
        mtnNear: Color(0xFF3F8AA6),
        mosque: Color(0xFF1E5468),
        mosqueSoft: Color(0xFF2A6A80),
        window: Color(0xFFF7D98A),
        waterBottom: Color(0xFF1B5E7C),
      );
    case PrayerPhase.afternoon: // Asr — warm, lowering golden light
      return const _Scene(
        sky: [Color(0xFF5E96C4), Color(0xFFBFC6A8), Color(0xFFF2CE85)],
        skyStops: [0.0, 0.55, 1.0],
        body: _Body.sun,
        bodyPos: Offset(0.76, 0.40),
        bodyR: 0.12,
        bodyColor: Color(0xFFF2AE44),
        bodyCore: Color(0xFFFCDF9A),
        glow: Color(0xFFF6D28A),
        stars: false,
        mtnFar: Color(0xFF6E97A0),
        mtnNear: Color(0xFF4F7E86),
        mosque: Color(0xFF274C54),
        mosqueSoft: Color(0xFF356A72),
        window: Color(0xFFFBD98A),
        waterBottom: Color(0xFF2E5A62),
      );
    case PrayerPhase.sunset: // Maghrib — orange/rose sunset at the horizon
      return const _Scene(
        sky: [Color(0xFF5A3A72), Color(0xFFC3563F), Color(0xFFF4B463)],
        skyStops: [0.0, 0.52, 1.0],
        body: _Body.sun,
        bodyPos: Offset(0.70, 0.58),
        bodyR: 0.145,
        bodyColor: Color(0xFFF07E3F),
        bodyCore: Color(0xFFFFC98A),
        glow: Color(0xFFF2A65A),
        stars: false,
        mtnFar: Color(0xFF5A3A62),
        mtnNear: Color(0xFF42284E),
        mosque: Color(0xFF291A3A),
        mosqueSoft: Color(0xFF3B2A50),
        window: Color(0xFFFBD38A),
        waterBottom: Color(0xFF301E40),
      );
    case PrayerPhase.night: // Isha — deep navy, full moon, stars
      return const _Scene(
        sky: [Color(0xFF0B1430), Color(0xFF1C2C54), Color(0xFF2B3F6E)],
        skyStops: [0.0, 0.6, 1.0],
        body: _Body.moon,
        bodyPos: Offset(0.74, 0.24),
        bodyR: 0.10,
        bodyColor: Color(0xFFEDE6CE),
        bodyCore: Color(0xFFFFFDF2),
        glow: Color(0xFFBFC6E0),
        stars: true,
        mtnFar: Color(0xFF1A2749),
        mtnNear: Color(0xFF111B38),
        mosque: Color(0xFF0C1530),
        mosqueSoft: Color(0xFF17213F),
        window: Color(0xFFF4CB78),
        waterBottom: Color(0xFF080F26),
      );
  }
}

/// Deterministic star field (upper sky), so it never flickers on rebuild.
const List<Offset> _stars = [
  Offset(0.10, 0.12), Offset(0.18, 0.22), Offset(0.30, 0.10),
  Offset(0.42, 0.18), Offset(0.52, 0.09), Offset(0.60, 0.16),
  Offset(0.12, 0.34), Offset(0.36, 0.30), Offset(0.86, 0.14),
  Offset(0.92, 0.28), Offset(0.66, 0.30), Offset(0.48, 0.34),
  Offset(0.22, 0.08), Offset(0.78, 0.36), Offset(0.06, 0.24),
];

// ── Full illustrated hero scene ────────────────────────────────────────────

/// A calm, illustrated prayer scene — themed to the prayer's time of day
/// (dawn, midday, afternoon, sunset or night): sky, sun or moon, layered
/// mountains, a domed mosque silhouette and its reflection on still water.
/// Painted (not an image asset) so it stays crisp and themes cleanly.
class MosqueScene extends StatelessWidget {
  const MosqueScene({super.key, this.prayer, this.borderRadius});

  final PrayerKey? prayer;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final phase =
        prayerPhaseForKey(prayer ?? PrayerKey.fajr);
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(26),
      child: CustomPaint(
        painter: _MosqueScenePainter(_sceneFor(phase)),
        size: Size.infinite,
      ),
    );
  }
}

class _MosqueScenePainter extends CustomPainter {
  _MosqueScenePainter(this.s);

  final _Scene s;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Sky.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: s.sky,
          stops: s.skyStops,
        ).createShader(rect),
    );

    // Stars (behind everything).
    if (s.stars) {
      final sp = Paint()..color = Colors.white;
      for (var i = 0; i < _stars.length; i++) {
        final o = _stars[i];
        final twinkle = 0.4 + 0.6 * ((i * 37) % 10) / 10.0;
        sp.color = Colors.white.withValues(alpha: 0.5 * twinkle);
        canvas.drawCircle(
            Offset(o.dx * w, o.dy * h), (i.isEven ? 1.3 : 1.9), sp);
      }
    }

    final waterY = h * 0.72;
    final bodyCenter = Offset(s.bodyPos.dx * w, s.bodyPos.dy * h);
    final bodyR = s.bodyR * w;

    _paintBody(canvas, bodyCenter, bodyR);

    // Far mountains.
    final far = Path()..moveTo(0, waterY);
    far.lineTo(0, h * 0.5);
    far.quadraticBezierTo(w * 0.18, h * 0.33, w * 0.36, h * 0.47);
    far.quadraticBezierTo(w * 0.52, h * 0.58, w * 0.7, h * 0.44);
    far.quadraticBezierTo(w * 0.88, h * 0.33, w, h * 0.46);
    far.lineTo(w, waterY);
    far.close();
    canvas.drawPath(far, Paint()..color = s.mtnFar.withValues(alpha: 0.95));

    // A faint distant mosque on the right.
    _distantMosque(canvas, Offset(w * 0.86, waterY), w * 0.055, h,
        s.mosqueSoft.withValues(alpha: 0.78));

    // Near hill left.
    final near = Path()..moveTo(0, waterY);
    near.lineTo(0, h * 0.6);
    near.quadraticBezierTo(w * 0.1, h * 0.52, w * 0.24, h * 0.6);
    near.quadraticBezierTo(w * 0.3, h * 0.64, w * 0.34, waterY);
    near.close();
    canvas.drawPath(near, Paint()..color = s.mtnNear);

    // Central mosque.
    _mainMosque(canvas, Offset(w * 0.40, waterY), w, h);

    // Water.
    final waterRect = Rect.fromLTRB(0, waterY, w, h);
    canvas.drawRect(
      waterRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [s.sky.last.withValues(alpha: 0.9), s.waterBottom],
        ).createShader(waterRect),
    );
    // Body reflection on the water.
    canvas.drawRect(
      Rect.fromCenter(
          center: Offset(bodyCenter.dx, (waterY + h) / 2),
          width: bodyR * 1.5,
          height: h - waterY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [s.bodyColor.withValues(alpha: 0.42), s.bodyColor.withValues(alpha: 0)],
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

  void _paintBody(Canvas canvas, Offset c, double r) {
    // Glow.
    final glowR = r * 2.6;
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [s.glow.withValues(alpha: 0.55), s.glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );
    final disc = Paint()
      ..shader = RadialGradient(
        colors: [s.bodyCore, s.bodyColor],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    switch (s.body) {
      case _Body.sun:
      case _Body.moon:
        canvas.drawCircle(c, r, disc);
        if (s.body == _Body.moon) {
          // Faint craters.
          final cr = Paint()..color = const Color(0xFFBFB79A).withValues(alpha: 0.35);
          canvas.drawCircle(Offset(c.dx - r * 0.3, c.dy - r * 0.2), r * 0.18, cr);
          canvas.drawCircle(Offset(c.dx + r * 0.25, c.dy + r * 0.1), r * 0.13, cr);
          canvas.drawCircle(Offset(c.dx + r * 0.05, c.dy + r * 0.4), r * 0.1, cr);
        }
      case _Body.crescent:
        // Full disc, then carve a sky-coloured disc out of it.
        final path = Path()
          ..addOval(Rect.fromCircle(center: c, radius: r))
          ..addOval(Rect.fromCircle(
              center: Offset(c.dx + r * 0.42, c.dy - r * 0.12), radius: r * 0.9))
          ..fillType = PathFillType.evenOdd;
        canvas.drawPath(path, disc);
    }
  }

  void _distantMosque(
      Canvas canvas, Offset base, double scale, double h, Color color) {
    final p = Paint()..color = color;
    final bw = scale;
    final bh = h * 0.12;
    canvas.drawRect(Rect.fromLTWH(base.dx - bw / 2, base.dy - bh, bw, bh), p);
    canvas.drawCircle(Offset(base.dx, base.dy - bh), bw * 0.55, p);
    canvas.drawRect(
        Rect.fromLTWH(base.dx + bw * 0.5, base.dy - bh * 1.5, bw * 0.22, bh * 1.5), p);
  }

  void _mainMosque(Canvas canvas, Offset base, double w, double h) {
    final cx = base.dx;
    final p = Paint()..color = s.mosque;
    final softP = Paint()..color = s.mosqueSoft;

    final bodyW = w * 0.34;
    final bodyH = h * 0.26;
    final bodyTop = base.dy - bodyH;
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - bodyW / 2, bodyTop, bodyW, bodyH),
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
    );
    canvas.drawRRect(body, p);

    final domeR = bodyW * 0.3;
    final domeCenter = Offset(cx, bodyTop);
    canvas.drawCircle(domeCenter, domeR, p);
    canvas.drawRect(Rect.fromLTWH(cx - domeR, bodyTop - 1, domeR * 2, domeR), p);
    _crescent(canvas, Offset(cx, bodyTop - domeR - h * 0.03), h * 0.016);

    final sideR = domeR * 0.55;
    for (final sx in [cx - bodyW * 0.33, cx + bodyW * 0.33]) {
      canvas.drawCircle(Offset(sx, bodyTop + bodyH * 0.1), sideR, softP);
    }

    final minW = bodyW * 0.1;
    final minH = bodyH * 1.35;
    for (final mx in [cx - bodyW * 0.56, cx + bodyW * 0.56]) {
      canvas.drawRect(Rect.fromLTWH(mx - minW / 2, base.dy - minH, minW, minH), p);
      canvas.drawCircle(Offset(mx, base.dy - minH), minW * 0.75, p);
      _crescent(canvas, Offset(mx, base.dy - minH - h * 0.02), h * 0.01);
    }

    final win = Paint()..color = s.window.withValues(alpha: 0.92);
    final doorW = bodyW * 0.14;
    final doorH = bodyH * 0.45;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - doorW / 2, base.dy - doorH, doorW, doorH),
        topLeft: Radius.circular(doorW / 2),
        topRight: Radius.circular(doorW / 2),
      ),
      win,
    );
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
    final p = Paint()..color = s.window;
    final path = Path()
      ..addOval(Rect.fromCircle(center: c, radius: r))
      ..addOval(Rect.fromCircle(center: Offset(c.dx + r * 0.5, c.dy), radius: r))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_MosqueScenePainter old) => old.s != s;
}

// ── Compact themed sky backdrop (for dense cards) ───────────────────────────

/// A lighter, text-friendly version of the scene: just the themed sky, a soft
/// celestial glow and (at night/dawn) stars and a low skyline silhouette.
/// Used behind the home "Current prayer" card, where content sits on top.
class PrayerSkyBackdrop extends StatelessWidget {
  const PrayerSkyBackdrop({super.key, required this.prayer, this.borderRadius});

  final PrayerKey prayer;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(30),
      child: CustomPaint(
        painter: _SkyBackdropPainter(_sceneFor(prayerPhaseForKey(prayer))),
        size: Size.infinite,
      ),
    );
  }
}

class _SkyBackdropPainter extends CustomPainter {
  _SkyBackdropPainter(this.s);

  final _Scene s;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: s.sky,
          stops: s.skyStops,
        ).createShader(rect),
    );

    if (s.stars) {
      final sp = Paint();
      for (var i = 0; i < _stars.length; i++) {
        final o = _stars[i];
        final twinkle = 0.4 + 0.6 * ((i * 37) % 10) / 10.0;
        sp.color = Colors.white.withValues(alpha: 0.5 * twinkle);
        canvas.drawCircle(
            Offset(o.dx * w, o.dy * h * 0.9), (i.isEven ? 1.1 : 1.6), sp);
      }
    }

    // Soft celestial glow in the top-right corner.
    final c = Offset(w * 0.86, h * 0.26);
    final r = h * 0.5;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [s.glow.withValues(alpha: 0.42), s.glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      h * 0.11,
      Paint()
        ..shader = RadialGradient(colors: [s.bodyCore, s.bodyColor])
            .createShader(Rect.fromCircle(center: c, radius: h * 0.11)),
    );

    // Faint skyline silhouette along the bottom for depth.
    final sky = Paint()..color = s.mosque.withValues(alpha: 0.38);
    final baseY = h;
    final p = Path()..moveTo(0, baseY);
    p.lineTo(0, baseY - h * 0.12);
    p.lineTo(w * 0.12, baseY - h * 0.12);
    p.lineTo(w * 0.12, baseY - h * 0.2);
    p.lineTo(w * 0.17, baseY - h * 0.2);
    p.lineTo(w * 0.17, baseY - h * 0.12);
    // small dome block
    p.lineTo(w * 0.3, baseY - h * 0.12);
    p.lineTo(w * 0.33, baseY - h * 0.22);
    p.lineTo(w * 0.36, baseY - h * 0.12);
    p.lineTo(w, baseY - h * 0.12);
    p.lineTo(w, baseY);
    p.close();
    canvas.drawPath(p, sky);
  }

  @override
  bool shouldRepaint(_SkyBackdropPainter old) => old.s != s;
}
