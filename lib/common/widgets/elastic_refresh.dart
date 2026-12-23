import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';

/// A tactile, fabric-like pull-to-refresh.
///
/// When the user pulls down, the page content slides downward naturally and a
/// white fabric surface stretches into the gap from the top edge, with a cute
/// 3D-style hand reaching in from above to grip the cloth. Folds, creases and
/// soft shadows make the fabric look real. Past the threshold the hand releases
/// and the cloth snaps back elastically while the refresh runs.
class ElasticRefresh extends StatelessWidget {
  const ElasticRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
  });

  // Set > 0 to freeze at a fixed pull for visual tuning, then reset to 0.
  static const double _debugPull = 0.0;

  final Future<void> Function() onRefresh;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomRefreshIndicator(
      onRefresh: onRefresh,
      offsetToArmed: 130,
      autoRebuild: false,
      builder: (context, child, controller) {
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final pull = _debugPull > 0
                ? _debugPull
                : controller.value.clamp(0.0, 1.8);
            final loading = controller.isLoading ||
                controller.isComplete ||
                controller.isFinalizing;

            final maxDrag = 160.0;
            final dragPx = pull * maxDrag;

            return Stack(
              children: [
                // ── Page content slides down ──
                Transform.translate(
                  offset: Offset(0, dragPx.clamp(0.0, maxDrag * 1.4)),
                  child: child,
                ),

                // ── Fabric + hand overlay ──
                if (pull > 0.001)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: (dragPx + 40).clamp(0.0, maxDrag * 1.6),
                    child: CustomPaint(
                      painter: _FabricPainter(
                        pull: pull,
                        loading: loading,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),

                // ── 3D hand ──
                if (pull > 0.05)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: (dragPx + 60).clamp(0.0, maxDrag * 1.6),
                    child: CustomPaint(
                      painter: _HandPainter(pull: pull),
                      child: const SizedBox.expand(),
                    ),
                  ),

                // ── Loading dots ──
                if (loading)
                  Positioned(
                    top: dragPx * 0.45,
                    left: 0,
                    right: 0,
                    child: const _LoadingDots(),
                  ),
              ],
            );
          },
        );
      },
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FABRIC PAINTER
// ─────────────────────────────────────────────────────────────────────────────

class _FabricPainter extends CustomPainter {
  _FabricPainter({required this.pull, required this.loading});

  final double pull;
  final bool loading;

  @override
  void paint(Canvas canvas, Size size) {
    if (pull < 0.001) return;

    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    // How far the fabric drapes down at center.
    final basePull = pull.clamp(0.0, 1.0);
    final overPull = (pull - 1.0).clamp(0.0, 0.8);
    final drapeY = h * (0.3 + 0.55 * basePull + 0.1 * overPull);

    // ── Main fabric body ──
    final fabricPath = Path();
    fabricPath.moveTo(0, 0);
    fabricPath.lineTo(w, 0);

    // Right side drape curve.
    fabricPath.cubicTo(
      w, drapeY * 0.3,
      cx + w * 0.28, drapeY * 0.75,
      cx, drapeY,
    );

    // Left side drape curve.
    fabricPath.cubicTo(
      cx - w * 0.28, drapeY * 0.75,
      0, drapeY * 0.3,
      0, 0,
    );

    fabricPath.close();

    // Soft off-white gradient for the fabric.
    final fabricPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFF8F6F3),
          const Color(0xFFF2EDE7),
          const Color(0xFFEAE4DC),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, drapeY));

    canvas.drawPath(fabricPath, fabricPaint);

    // ── Fabric folds (sinusoidal creases) ──
    _drawFolds(canvas, size, cx, drapeY, basePull);

    // ── Edge shadow under the fabric ──
    _drawEdgeShadow(canvas, size, cx, drapeY, basePull);

    // ── Subtle grab point highlight ──
    if (basePull > 0.15) {
      final highlightPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.6 * basePull)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(Offset(cx, drapeY - 6), 10 + 4 * basePull, highlightPaint);
    }
  }

  void _drawFolds(Canvas canvas, Size size, double cx, double drapeY, double basePull) {
    final w = size.width;
    final foldCount = 7;
    final foldStrength = 0.04 + 0.08 * basePull;

    for (int i = 0; i < foldCount; i++) {
      final t = (i + 1) / (foldCount + 1);
      final x = w * t;
      final distFromCenter = (x - cx).abs() / (w * 0.5);

      // Folds are deeper near the center where the fabric gathers.
      final depth = foldStrength * (1.0 - distFromCenter * 0.6);
      if (depth < 0.005) continue;

      // Each fold is a curved line from top to the drape edge.
      final foldPath = Path();
      final startY = 0.0;

      // The fold follows the fabric contour with a slight wave.
      final endFrac = 1.0 - distFromCenter * 0.4;
      final endY = drapeY * endFrac;

      foldPath.moveTo(x, startY);

      final segments = 8;
      for (int s = 1; s <= segments; s++) {
        final st = s / segments;
        final baseX = x + (cx - x) * st * 0.3;
        final baseY = startY + (endY - startY) * st;
        final wave = math.sin(st * math.pi * 2.5) * depth * w * 0.08;
        foldPath.lineTo(baseX + wave, baseY);
      }

      // Shadow side of fold.
      canvas.drawPath(
        foldPath,
        Paint()
          ..color = const Color(0xFF8B7E72).withValues(alpha: depth * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );

      // Highlight side of fold (offset slightly).
      final highlightPath = Path();
      highlightPath.moveTo(x + 2, startY);
      for (int s = 1; s <= segments; s++) {
        final st = s / segments;
        final baseX = x + 2 + (cx - x) * st * 0.3;
        final baseY = startY + (endY - startY) * st;
        final wave = math.sin(st * math.pi * 2.5) * depth * w * 0.08;
        highlightPath.lineTo(baseX + wave, baseY);
      }

      canvas.drawPath(
        highlightPath,
        Paint()
          ..color = Colors.white.withValues(alpha: depth * 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
  }

  void _drawEdgeShadow(Canvas canvas, Size size, double cx, double drapeY, double basePull) {
    final w = size.width;
    final shadowPath = Path();

    shadowPath.moveTo(0, 0);

    // Follow the same drape contour, offset down slightly.
    shadowPath.cubicTo(
      0, drapeY * 0.3 + 6,
      cx - w * 0.28, drapeY * 0.75 + 6,
      cx, drapeY + 6,
    );
    shadowPath.cubicTo(
      cx + w * 0.28, drapeY * 0.75 + 6,
      w, drapeY * 0.3 + 6,
      w, 0,
    );

    // Reverse along the fabric edge to create a thin shadow band.
    shadowPath.lineTo(w, 0);
    shadowPath.cubicTo(
      w, drapeY * 0.3,
      cx + w * 0.28, drapeY * 0.75,
      cx, drapeY,
    );
    shadowPath.cubicTo(
      cx - w * 0.28, drapeY * 0.75,
      0, drapeY * 0.3,
      0, 0,
    );

    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = const Color(0x30000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + 3 * basePull),
    );
  }

  @override
  bool shouldRepaint(_FabricPainter old) =>
      old.pull != pull || old.loading != loading;
}

// ─────────────────────────────────────────────────────────────────────────────
// HAND PAINTER — cute 3D-style cartoon hand reaching from the top
// ─────────────────────────────────────────────────────────────────────────────

class _HandPainter extends CustomPainter {
  _HandPainter({required this.pull});

  final double pull;

  @override
  void paint(Canvas canvas, Size size) {
    if (pull < 0.05) return;

    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    final basePull = pull.clamp(0.0, 1.0);
    final drapeY = h * (0.3 + 0.55 * basePull);

    final handCenterX = cx;
    final handBottomY = drapeY - 10;

    final opacity = (pull * 3.0).clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(handCenterX, handBottomY);

    final handScale = 0.75 + 0.25 * basePull;
    canvas.scale(handScale, handScale);

    _drawHand(canvas, opacity);

    canvas.restore();
  }

  void _drawHand(Canvas canvas, double opacity) {
    final skin = const Color(0xFFFABE9B).withValues(alpha: opacity);
    final skinDark = const Color(0xFFE8956A).withValues(alpha: opacity);
    final skinLight = const Color(0xFFFFD8C2).withValues(alpha: opacity);

    // ── Soft drop shadow under the whole hand ──
    canvas.drawOval(
      const Rect.fromLTWH(-20, -6, 40, 14),
      Paint()
        ..color = const Color(0x18000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // ── Wrist (extends up off-screen) ──
    final wristPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [skinDark, skin, skinLight, skin],
        stops: const [0.0, 0.3, 0.55, 1.0],
      ).createShader(const Rect.fromLTWH(-14, -130, 28, 70));

    final wrist = Path();
    wrist.moveTo(-14, -130);
    wrist.cubicTo(-15, -90, -16, -68, -18, -55);
    wrist.lineTo(18, -55);
    wrist.cubicTo(16, -68, 15, -90, 14, -130);
    wrist.close();
    canvas.drawPath(wrist, wristPaint);

    // ── Palm (organic oval, slightly wider than wrist) ──
    final palmPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.1),
        radius: 1.0,
        colors: [skinLight, skin, skinDark],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(const Rect.fromLTWH(-22, -60, 44, 48));

    final palm = Path();
    palm.moveTo(-14, -58);
    palm.cubicTo(-22, -54, -24, -36, -22, -20);
    palm.cubicTo(-20, -14, -16, -12, -8, -14);
    palm.lineTo(8, -14);
    palm.cubicTo(16, -12, 20, -14, 22, -20);
    palm.cubicTo(24, -36, 22, -54, 14, -58);
    palm.close();
    canvas.drawPath(palm, palmPaint);

    // Palm crease lines.
    canvas.drawPath(
      Path()
        ..moveTo(-12, -34)
        ..cubicTo(-6, -30, 4, -30, 10, -34),
      Paint()
        ..color = skinDark.withValues(alpha: opacity * 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // ── Thumb (on the left, curling around) ──
    final thumb = Path();
    thumb.moveTo(-20, -40);
    thumb.cubicTo(-30, -34, -32, -20, -26, -12);
    thumb.cubicTo(-22, -6, -16, -6, -14, -10);
    thumb.cubicTo(-12, -14, -14, -22, -16, -30);
    thumb.cubicTo(-17, -34, -18, -38, -20, -40);
    canvas.drawPath(thumb, Paint()..color = skin);

    // Thumb highlight.
    canvas.drawPath(
      Path()
        ..moveTo(-26, -30)
        ..cubicTo(-28, -22, -26, -14, -22, -10),
      Paint()
        ..color = skinLight.withValues(alpha: opacity * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // ── Four fingers reaching down ──
    _drawFinger(canvas, -11, -16, -9, 8, 7.5, skin, skinLight, skinDark, opacity);
    _drawFinger(canvas, -2, -14, 0, 12, 8.0, skin, skinLight, skinDark, opacity);
    _drawFinger(canvas, 7, -16, 8, 6, 7.0, skin, skinLight, skinDark, opacity);
    _drawFinger(canvas, 15, -20, 15, 0, 6.0, skin, skinLight, skinDark, opacity);

    // ── Knuckle bumps at the base of each finger ──
    for (final kx in [-11.0, -2.0, 7.0, 15.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(kx, -16), width: 8, height: 5),
        Paint()
          ..color = skinLight.withValues(alpha: opacity * 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
  }

  void _drawFinger(
    Canvas canvas,
    double startX, double startY,
    double endX, double endY,
    double width,
    Color skin, Color light, Color dark,
    double opacity,
  ) {
    final halfW = width / 2;

    // Finger body — plump sausage shape via cubic curves.
    final body = Path();
    body.moveTo(startX - halfW, startY);
    body.cubicTo(
      startX - halfW - 1, (startY + endY) * 0.45,
      endX - halfW, endY - 6,
      endX, endY + halfW * 0.4,
    );
    body.cubicTo(
      endX + halfW, endY - 6,
      startX + halfW + 1, (startY + endY) * 0.45,
      startX + halfW, startY,
    );
    body.close();

    // Gradient across the finger for roundness.
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [dark, skin, light, skin],
          stops: const [0.0, 0.3, 0.6, 1.0],
        ).createShader(Rect.fromLTWH(endX - halfW, startY, width, endY - startY)),
    );

    // Rounded fingertip highlight.
    canvas.drawCircle(
      Offset(endX - 0.5, endY - 0.5),
      halfW * 0.5,
      Paint()
        ..color = light.withValues(alpha: opacity * 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    // Tiny nail at tip.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(endX, endY - 1.5),
        width: halfW * 0.75,
        height: halfW * 0.4,
      ),
      Paint()..color = const Color(0xFFFFE8D8).withValues(alpha: opacity * 0.7),
    );

    // Finger joint crease.
    final jointY = startY + (endY - startY) * 0.45;
    canvas.drawPath(
      Path()
        ..moveTo(startX - halfW * 0.6, jointY)
        ..cubicTo(startX, jointY + 1.5, endX, jointY + 1.5, startX + halfW * 0.6, jointY),
      Paint()
        ..color = dark.withValues(alpha: opacity * 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );
  }

  @override
  bool shouldRepaint(_HandPainter old) => old.pull != pull;
}

// ─────────────────────────────────────────────────────────────────────────────
// LOADING DOTS — three pulsing dots while refreshing
// ─────────────────────────────────────────────────────────────────────────────

class _LoadingDots extends StatefulWidget {
  const _LoadingDots();

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            final phase = (_c.value * 3 - i).clamp(0.0, 1.0);
            final scale = 0.5 + 0.5 * math.sin(phase * math.pi);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2E6B4F),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
