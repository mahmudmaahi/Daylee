import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A single step in a coach-mark tour: a bubble that points at a real on-screen
/// element (identified by [targetKey]).
class CoachStep {
  const CoachStep({
    required this.targetKey,
    required this.title,
    required this.body,
    this.icon,
    this.radius = 16,
  });

  final GlobalKey targetKey;
  final String title;
  final String body;
  final IconData? icon;
  final double radius;
}

/// Shows a guided, spotlight-style coach-mark tour over the current screen: a
/// dark scrim with a cut-out around each target and a bubble explaining it.
/// Steps whose target can't be measured are skipped. Returns when the user
/// finishes or skips.
Future<void> showCoachTour(
  BuildContext context,
  List<CoachStep> steps,
) async {
  if (steps.isEmpty) return;
  final overlay = Overlay.of(context, rootOverlay: true);
  final completer = Completer<void>();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _CoachOverlay(
      steps: steps,
      onDone: () {
        entry.remove();
        if (!completer.isCompleted) completer.complete();
      },
    ),
  );
  overlay.insert(entry);
  await completer.future;
}

class _CoachOverlay extends StatefulWidget {
  const _CoachOverlay({required this.steps, required this.onDone});

  final List<CoachStep> steps;
  final VoidCallback onDone;

  @override
  State<_CoachOverlay> createState() => _CoachOverlayState();
}

class _CoachOverlayState extends State<_CoachOverlay> {
  int _i = 0;

  Rect? _targetRect(CoachStep step) {
    final ctx = step.targetKey.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final pos = box.localToGlobal(Offset.zero);
    return pos & box.size;
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_i >= widget.steps.length - 1) {
      widget.onDone();
    } else {
      setState(() => _i++);
    }
  }

  void _back() {
    if (_i > 0) setState(() => _i--);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final size = media.size;
    final step = widget.steps[_i];
    final rect = _targetRect(step);
    final hole = rect?.inflate(8);

    const bubbleW = 320.0;
    final maxW = size.width - 24;
    final w = bubbleW > maxW ? maxW : bubbleW;

    // Place the bubble below the target when it sits in the top half, else above.
    final below = (hole?.center.dy ?? size.height * 0.4) < size.height * 0.52;
    double left =
        (hole?.center.dx ?? size.width / 2) - w / 2;
    left = left.clamp(12.0, size.width - w - 12);

    final bubble = _CoachBubble(
      step: step,
      index: _i,
      total: widget.steps.length,
      onNext: _next,
      onBack: _i > 0 ? _back : null,
      onSkip: widget.onDone,
      width: w,
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Scrim with a cut-out around the target. Tap anywhere to advance.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              child: CustomPaint(
                painter: _ScrimPainter(hole: hole, radius: step.radius),
              ),
            ),
          ),
          // Highlight ring around the target.
          if (hole != null)
            Positioned(
              left: hole.left,
              top: hole.top,
              width: hole.width,
              height: hole.height,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(step.radius + 2),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.9),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          // Bubble.
          Positioned(
            left: left,
            top: below ? (hole?.bottom ?? size.height * 0.4) + 14 : null,
            bottom: below
                ? null
                : size.height - (hole?.top ?? size.height * 0.6) + 14,
            child: bubble,
          ),
        ],
      ),
    );
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter({required this.hole, required this.radius});

  final Rect? hole;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    final scrim = Paint()..color = Colors.black.withValues(alpha: 0.72);
    if (hole == null) {
      canvas.drawRect(full, scrim);
      return;
    }
    final path = Path()
      ..addRect(full)
      ..addRRect(RRect.fromRectAndRadius(hole!, Radius.circular(radius)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, scrim);
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.hole != hole;
}

class _CoachBubble extends StatelessWidget {
  const _CoachBubble({
    required this.step,
    required this.index,
    required this.total,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
    required this.width,
  });

  final CoachStep step;
  final int index;
  final int total;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback onSkip;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = index == total - 1;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (step.icon != null) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(step.icon, size: 20,
                        color: theme.colorScheme.primary),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    step.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              step.body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                // Progress dots.
                for (var i = 0; i < total; i++)
                  Container(
                    margin: const EdgeInsets.only(right: 5),
                    width: i == index ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == index
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                const Spacer(),
                if (!last)
                  TextButton(
                    onPressed: onSkip,
                    child: const Text('Skip'),
                  ),
                if (onBack != null)
                  TextButton(onPressed: onBack, child: const Text('Back')),
                FilledButton(
                  onPressed: onNext,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(last ? 'Done' : 'Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Info dot (on-demand bubble) ───────────────────────────────

/// A small tappable "(i)" that reveals an explanation bubble anchored beneath
/// it — the on-demand version of a coach-mark. Use on finance section headers.
class InfoDot extends StatefulWidget {
  const InfoDot({
    super.key,
    required this.title,
    required this.body,
    this.icon,
    this.size = 20,
  });

  final String title;
  final String body;
  final IconData? icon;
  final double size;

  @override
  State<InfoDot> createState() => _InfoDotState();
}

class _InfoDotState extends State<InfoDot> {
  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;

  void _toggle() {
    if (_entry != null) {
      _hide();
    } else {
      _show();
    }
  }

  void _hide() {
    _entry?.remove();
    _entry = null;
  }

  void _show() {
    final theme = Theme.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    const w = 280.0;
    _entry = OverlayEntry(
      builder: (ctx) {
        return Stack(
          children: [
            // Dismiss barrier.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _hide,
              ),
            ),
            CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(8, 8),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: w,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.24),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(widget.icon ?? Icons.info_outline_rounded,
                              size: 18, color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.body,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_entry!);
  }

  @override
  void dispose() {
    _entry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CompositedTransformTarget(
      link: _link,
      child: InkResponse(
        onTap: _toggle,
        radius: widget.size,
        child: Icon(
          Icons.info_outline_rounded,
          size: widget.size,
          color: theme.colorScheme.primary.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}
