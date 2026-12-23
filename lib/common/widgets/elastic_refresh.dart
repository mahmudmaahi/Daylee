import 'dart:ui' as ui;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_shaders/flutter_shaders.dart';

import '../../core/constants/app_colors.dart';

/// A tactile, cloth-style pull-to-refresh.
///
/// As you pull, the live page is snapshotted and run through a fragment shader
/// ([`shaders/cloth_refresh.frag`]) that gathers it toward a grab point near the
/// top — the screen pinches and lifts into a peak with fabric folds radiating
/// down, as if a finger grabbed it like a handkerchief. Past the threshold it
/// arms; on release it springs back and a soft shimmer sweeps the folds while
/// refreshing.
///
/// Reused across every scrolling screen for one consistent feel. If the shader
/// has not loaded yet it falls back to the plain content (never blocks the UI).
class ElasticRefresh extends StatefulWidget {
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
  State<ElasticRefresh> createState() => _ElasticRefreshState();
}

class _ElasticRefreshState extends State<ElasticRefresh>
    with SingleTickerProviderStateMixin {
  // Set > 0 to freeze the warp at a fixed pull for visual tuning, then reset.
  static const double _debugPull = 0.0;

  ui.FragmentProgram? _program;
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final program =
          await ui.FragmentProgram.fromAsset('shaders/cloth_refresh.frag');
      if (mounted) setState(() => _program = program);
    } catch (_) {
      // Leave _program null — the widget just shows plain content.
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  bool _activeFor(IndicatorController c) =>
      _debugPull > 0 ||
      c.value > 0.001 ||
      c.isArmed ||
      c.isLoading ||
      c.isComplete ||
      c.isFinalizing;

  @override
  Widget build(BuildContext context) {
    return CustomRefreshIndicator(
      onRefresh: widget.onRefresh,
      offsetToArmed: 120,
      autoRebuild: false,
      builder: (context, child, controller) {
        return AnimatedBuilder(
          animation: Listenable.merge([controller, _t]),
          builder: (context, _) {
            final program = _program;
            final active = _activeFor(controller);

            if (!active || program == null) {
              if (_t.isAnimating) _t.stop();
              return child;
            }
            if (!_t.isAnimating) _t.repeat();

            final loading = controller.isLoading ||
                controller.isComplete ||
                controller.isFinalizing;
            final pull =
                _debugPull > 0 ? _debugPull : controller.value.clamp(0.0, 1.6);
            final time =
                (DateTime.now().millisecondsSinceEpoch % 100000) / 1000.0;

            return AnimatedSampler(
              (image, size, canvas) {
                final shader = program.fragmentShader()
                  ..setFloat(0, size.width)
                  ..setFloat(1, size.height)
                  ..setFloat(2, pull)
                  ..setFloat(3, 0.5)
                  ..setFloat(4, time)
                  ..setFloat(5, loading ? 1.0 : 0.0)
                  ..setImageSampler(0, image);
                canvas.drawRect(
                  Offset.zero & size,
                  Paint()..shader = shader,
                );
              },
              child: child,
            );
          },
        );
      },
      child: widget.child,
    );
  }
}
