import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/utils/moon_phase.dart';
import '../../data/services/weather_service.dart';

/// Colours and icon for one kind of weather.
class WeatherLook {
  const WeatherLook(this.top, this.bottom);

  final Color top;
  final Color bottom;

  static WeatherLook of(WeatherKind kind, bool isDay) {
    if (!isDay) {
      return switch (kind) {
        WeatherKind.clear => const WeatherLook(Color(0xFF0B1030), Color(0xFF2B2F6B)),
        WeatherKind.partlyCloudy => const WeatherLook(Color(0xFF111735), Color(0xFF39406F)),
        WeatherKind.cloudy => const WeatherLook(Color(0xFF1B2133), Color(0xFF3B4259)),
        WeatherKind.fog => const WeatherLook(Color(0xFF232838), Color(0xFF4A5064)),
        WeatherKind.drizzle => const WeatherLook(Color(0xFF16203A), Color(0xFF34476B)),
        WeatherKind.rain => const WeatherLook(Color(0xFF0E1628), Color(0xFF2A3A5C)),
        WeatherKind.thunder => const WeatherLook(Color(0xFF0B0D1C), Color(0xFF2B2447)),
        WeatherKind.snow => const WeatherLook(Color(0xFF1B2640), Color(0xFF51648C)),
      };
    }
    return switch (kind) {
      WeatherKind.clear => const WeatherLook(Color(0xFF1E88E5), Color(0xFF6DC3FF)),
      WeatherKind.partlyCloudy => const WeatherLook(Color(0xFF3E8FD8), Color(0xFF9CCBEF)),
      WeatherKind.cloudy => const WeatherLook(Color(0xFF6B7C93), Color(0xFFA9B6C6)),
      WeatherKind.fog => const WeatherLook(Color(0xFF8A97A6), Color(0xFFC3CCD6)),
      WeatherKind.drizzle => const WeatherLook(Color(0xFF55708F), Color(0xFF8FA7BF)),
      WeatherKind.rain => const WeatherLook(Color(0xFF3F5673), Color(0xFF6F89A6)),
      WeatherKind.thunder => const WeatherLook(Color(0xFF2E3550), Color(0xFF5A5F82)),
      WeatherKind.snow => const WeatherLook(Color(0xFF7C9CC4), Color(0xFFD5E3F3)),
    };
  }
}

IconData weatherIconFor(WeatherKind kind, bool isDay) {
  switch (kind) {
    case WeatherKind.clear:
      return isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round;
    case WeatherKind.partlyCloudy:
      return isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded;
    case WeatherKind.cloudy:
      return Icons.cloud_rounded;
    case WeatherKind.fog:
      return Icons.foggy;
    case WeatherKind.drizzle:
      return Icons.grain_rounded;
    case WeatherKind.rain:
      return Icons.water_drop_rounded;
    case WeatherKind.thunder:
      return Icons.thunderstorm_rounded;
    case WeatherKind.snow:
      return Icons.ac_unit_rounded;
  }
}

/// An animated weather banner: gradient sky with sun rays, drifting clouds,
/// rain, snow, fog, stars or lightning depending on the weather. Place
/// content on top through [child].
class WeatherBackdrop extends StatefulWidget {
  const WeatherBackdrop({
    super.key,
    required this.kind,
    required this.isDay,
    this.child,
    this.borderRadius = BorderRadius.zero,
    this.intensity = 1,
  });

  final WeatherKind kind;
  final bool isDay;
  final Widget? child;
  final BorderRadius borderRadius;

  /// Scales the number of particles (use less on small cards).
  final double intensity;

  @override
  State<WeatherBackdrop> createState() => _WeatherBackdropState();
}

class _WeatherBackdropState extends State<WeatherBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = WeatherLook.of(widget.kind, widget.isDay);
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [look.top, look.bottom],
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) => CustomPaint(
                    painter: _SkyPainter(
                      t: _c.value,
                      kind: widget.kind,
                      isDay: widget.isDay,
                      intensity: widget.intensity,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.child != null) widget.child!,
          ],
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.t,
    required this.kind,
    required this.isDay,
    required this.intensity,
  });

  final double t; // 0..1 over 24s
  final WeatherKind kind;
  final bool isDay;
  final double intensity;

  double _r(int i, [int salt = 0]) {
    final v = math.sin((i + 1) * 12.9898 + salt * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case WeatherKind.clear:
        isDay ? _sun(canvas, size) : _stars(canvas, size);
      case WeatherKind.partlyCloudy:
        isDay ? _sun(canvas, size, small: true) : _stars(canvas, size, few: true);
        _clouds(canvas, size, count: 3, alpha: 0.85);
      case WeatherKind.cloudy:
        _clouds(canvas, size, count: 5, alpha: 0.8);
      case WeatherKind.fog:
        _fog(canvas, size);
      case WeatherKind.drizzle:
        _clouds(canvas, size, count: 4, alpha: 0.7, dark: true);
        _rain(canvas, size, count: 28, length: 10, speed: 1.1);
      case WeatherKind.rain:
        _clouds(canvas, size, count: 5, alpha: 0.75, dark: true);
        _rain(canvas, size, count: 60, length: 16, speed: 1.8);
      case WeatherKind.thunder:
        _clouds(canvas, size, count: 5, alpha: 0.8, dark: true);
        _rain(canvas, size, count: 70, length: 18, speed: 2.1);
        _lightning(canvas, size);
      case WeatherKind.snow:
        _clouds(canvas, size, count: 4, alpha: 0.7);
        _snow(canvas, size);
    }
  }

  void _sun(Canvas canvas, Size size, {bool small = false}) {
    final center = Offset(size.width * 0.82, size.height * 0.2);
    final base = math.min(size.width, size.height) * (small ? 0.16 : 0.22);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE9A0).withValues(alpha: 0.95),
          const Color(0xFFFFD36B).withValues(alpha: 0.35),
          const Color(0x00FFD36B),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: base * 3));
    canvas.drawCircle(center, base * 3, glow);

    // Slowly turning rays.
    final rays = Paint()
      ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.28)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = t * 2 * math.pi + i * math.pi / 8;
      final p1 = center + Offset(math.cos(a), math.sin(a)) * (base * 1.25);
      final p2 = center + Offset(math.cos(a), math.sin(a)) * (base * (i.isEven ? 2.1 : 1.7));
      canvas.drawLine(p1, p2, rays);
    }
    canvas.drawCircle(center, base, Paint()..color = const Color(0xFFFFE27A));
  }

  /// The real phase for today: dark disc, then the lit part bounded by the
  /// terminator (an ellipse whose width follows the phase).
  void _moonDisc(Canvas canvas, Offset c, double r, MoonPhase phase) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF9AA4B8).withValues(alpha: 0.22));
    final angle = 2 * math.pi * phase.fractionOfCycle; // 0 new .. pi full
    final k = math.cos(angle); // 1 new .. -1 full
    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (!phase.waxing) canvas.scale(-1, 1); // waning: lit side on the left
    final lit = Path()
      ..moveTo(0, -r)
      ..arcTo(Rect.fromCircle(center: Offset.zero, radius: r), -math.pi / 2, math.pi, false)
      ..arcTo(
        Rect.fromCenter(center: Offset.zero, width: 2 * r * k.abs().clamp(0.001, 1.0), height: 2 * r),
        math.pi / 2,
        k > 0 ? -math.pi : math.pi,
        false,
      )
      ..close();
    canvas.drawPath(lit, Paint()..color = const Color(0xFFF4F1DE));
    canvas.restore();
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  void _stars(Canvas canvas, Size size, {bool few = false}) {
    final n = ((few ? 18 : 40) * intensity).round();
    final p = Paint();
    for (var i = 0; i < n; i++) {
      final x = _r(i) * size.width;
      final y = _r(i, 1) * size.height * 0.7;
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 6 + i));
      p.color = Colors.white.withValues(alpha: tw * 0.9);
      canvas.drawCircle(Offset(x, y), 0.8 + _r(i, 2) * 1.4, p);
    }
    // Moon
    final moon = Offset(size.width * 0.82, size.height * 0.2);
    final r = math.min(size.width, size.height) * 0.11;
    canvas.drawCircle(
      moon,
      r * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFDCE6FF).withValues(alpha: 0.35),
            const Color(0x00DCE6FF),
          ],
        ).createShader(Rect.fromCircle(center: moon, radius: r * 2.4)),
    );
    _moonDisc(canvas, moon, r, MoonPhase.at(DateTime.now()));
  }

  void _clouds(Canvas canvas, Size size,
      {required int count, required double alpha, bool dark = false}) {
    final n = (count * intensity.clamp(0.6, 1.4)).round().clamp(2, 8);
    for (var i = 0; i < n; i++) {
      final speed = 0.5 + _r(i, 3) * 0.9;
      final w = size.width * (0.45 + _r(i, 4) * 0.35);
      final h = w * 0.34;
      final span = size.width + w * 1.2;
      final x = ((t * speed * span + _r(i, 5) * span) % span) - w * 0.9;
      final y = size.height * (0.04 + _r(i, 6) * 0.5);
      final color = (dark ? const Color(0xFFC9D3E0) : Colors.white)
          .withValues(alpha: alpha * (0.35 + _r(i, 7) * 0.3));
      _cloud(canvas, Offset(x, y), w, h, color);
    }
  }

  void _cloud(Canvas canvas, Offset o, double w, double h, Color color) {
    final p = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.18);
    final base = RRect.fromRectAndRadius(
      Rect.fromLTWH(o.dx, o.dy + h * 0.45, w, h * 0.55),
      Radius.circular(h * 0.28),
    );
    canvas.drawRRect(base, p);
    canvas.drawCircle(Offset(o.dx + w * 0.30, o.dy + h * 0.45), h * 0.46, p);
    canvas.drawCircle(Offset(o.dx + w * 0.55, o.dy + h * 0.30), h * 0.58, p);
    canvas.drawCircle(Offset(o.dx + w * 0.78, o.dy + h * 0.50), h * 0.40, p);
  }

  void _rain(Canvas canvas, Size size,
      {required int count, required double length, required double speed}) {
    final n = (count * intensity).round();
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    for (var i = 0; i < n; i++) {
      final lane = _r(i, 8);
      final phase = ((t * 24 * speed / 3) + _r(i, 9)) % 1.0;
      final x = lane * (size.width + 60) - 30 + phase * 18;
      final y = phase * (size.height + 40) - 20;
      p.color = Colors.white.withValues(alpha: 0.18 + 0.32 * _r(i, 10));
      canvas.drawLine(Offset(x, y), Offset(x - 4, y + length), p);
    }
  }

  void _snow(Canvas canvas, Size size) {
    final n = (46 * intensity).round();
    final p = Paint();
    for (var i = 0; i < n; i++) {
      final phase = ((t * 24 / 9) * (0.6 + _r(i, 11) * 0.8) + _r(i, 12)) % 1.0;
      final x = _r(i, 13) * size.width + math.sin(phase * 8 + i) * 12;
      final y = phase * (size.height + 20) - 10;
      p.color = Colors.white.withValues(alpha: 0.5 + 0.4 * _r(i, 14));
      canvas.drawCircle(Offset(x, y), 1.4 + _r(i, 15) * 2.2, p);
    }
  }

  void _fog(Canvas canvas, Size size) {
    for (var i = 0; i < 5; i++) {
      final dx = math.sin(t * 2 * math.pi + i) * size.width * 0.08;
      final rect = Rect.fromLTWH(
        -size.width * 0.1 + dx,
        size.height * (0.1 + i * 0.17),
        size.width * 1.2,
        size.height * 0.16,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size.height * 0.08)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
  }

  void _lightning(Canvas canvas, Size size) {
    // Two quick flashes per cycle.
    final phase = (t * 24) % 8; // seconds in an 8s loop
    double flash = 0;
    if (phase > 1.0 && phase < 1.15) flash = 1 - (phase - 1.0) / 0.15;
    if (phase > 1.3 && phase < 1.4) flash = 0.7 * (1 - (phase - 1.3) / 0.1);
    if (flash <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: 0.35 * flash),
    );
    final bolt = Path()
      ..moveTo(size.width * 0.55, 0)
      ..lineTo(size.width * 0.48, size.height * 0.35)
      ..lineTo(size.width * 0.56, size.height * 0.35)
      ..lineTo(size.width * 0.47, size.height * 0.7);
    canvas.drawPath(
      bolt,
      Paint()
        ..color = const Color(0xFFFFF7C2).withValues(alpha: flash)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) =>
      old.t != t || old.kind != kind || old.isDay != isDay;
}
