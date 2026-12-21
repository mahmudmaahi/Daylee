import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/nav/nav_config.dart';

/// Floating, rounded "liquid glass" navigation bar: a frosted blurred pill
/// with a glossy highlight that glides between sections. Dragging a finger
/// across it scrubs through the tabs.
class GlassNavBar extends StatefulWidget {
  const GlassNavBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelected,
  });

  final List<AppTab> tabs;
  final int index;
  final ValueChanged<int> onSelected;

  static const double height = 68;
  static const double bottomGap = 14;

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar> {
  double? _dragIndex;

  void _select(int i) {
    if (i == widget.index) return;
    HapticFeedback.selectionClick();
    widget.onSelected(i);
  }

  int _indexAt(double dx, double width) {
    final n = widget.tabs.length;
    return (dx / width * n).floor().clamp(0, n - 1).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final n = widget.tabs.length;

    final glassTop = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.78);
    final glassBottom = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.52);
    final rim = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.9);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        GlassNavBar.bottomGap + MediaQuery.of(context).viewPadding.bottom,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              height: GlassNavBar.height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [glassTop, glassBottom],
                ),
                border: Border.all(color: rim, width: 1.2),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final itemW = w / n;
                  final active = _dragIndex ?? widget.index.toDouble();
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) =>
                        setState(() => _dragIndex = d.localPosition.dx / itemW - 0.5),
                    onHorizontalDragUpdate: (d) {
                      final pos = (d.localPosition.dx / itemW - 0.5)
                          .clamp(0.0, n - 1.0)
                          .toDouble();
                      setState(() => _dragIndex = pos);
                      _select(_indexAt(d.localPosition.dx, w));
                    },
                    onHorizontalDragEnd: (_) => setState(() => _dragIndex = null),
                    onHorizontalDragCancel: () => setState(() => _dragIndex = null),
                    child: Stack(
                      children: [
                        // The gliding "liquid" lens behind the active item.
                        AnimatedPositioned(
                          duration: _dragIndex == null
                              ? const Duration(milliseconds: 420)
                              : Duration.zero,
                          curve: Curves.easeOutBack,
                          left: active.clamp(0.0, n - 1.0) * itemW + 6,
                          top: 6,
                          width: itemW - 12,
                          height: GlassNavBar.height - 12,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  primary.withValues(alpha: isDark ? 0.55 : 0.30),
                                  primary.withValues(alpha: isDark ? 0.28 : 0.12),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: isDark ? 0.28 : 0.85,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.30),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < n; i++)
                              Expanded(
                                child: _NavItem(
                                  tab: widget.tabs[i],
                                  selected: i == widget.index,
                                  onTap: () => _select(i),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final idle = theme.colorScheme.onSurface.withValues(alpha: 0.55);
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: InkResponse(
        onTap: onTap,
        highlightShape: BoxShape.rectangle,
        radius: 34,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: Icon(
                selected ? tab.selectedIcon : tab.icon,
                size: 24,
                color: selected ? primary : idle,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? primary : idle,
              ),
              child: Text(tab.label, maxLines: 1, overflow: TextOverflow.clip),
            ),
          ],
        ),
      ),
    );
  }
}
