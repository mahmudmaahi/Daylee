import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/bootstrap.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/nav/nav_config.dart';

/// Choose which sections appear in the bottom bar and in what order. Changes
/// apply instantly.
Future<void> showNavSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _NavSettings(),
  );
}

class _NavSettings extends StatefulWidget {
  const _NavSettings();

  @override
  State<_NavSettings> createState() => _NavSettingsState();
}

class _NavSettingsState extends State<_NavSettings> {
  late List<AppTab> _order;
  late Set<AppTab> _on;

  @override
  void initState() {
    super.initState();
    final enabled = NavConfig.enabled;
    _on = enabled.toSet();
    _order = [
      ...enabled,
      ...AppTab.values.where((t) => !_on.contains(t)),
    ];
  }

  Future<void> _persist() async {
    await NavConfig.save(_order.where(_on.contains).toList());
  }

  void _toggle(AppTab tab, bool value) {
    if (tab.isRequired) return;
    setState(() {
      if (value) {
        _on.add(tab);
        // Newly switched-on sections join just before Settings.
        _order.remove(tab);
        final settingsAt = _order.indexOf(AppTab.settings);
        _order.insert(settingsAt < 0 ? _order.length : settingsAt, tab);
      } else {
        _on.remove(tab);
      }
    });
    HapticFeedback.selectionClick();
    _persist();
  }

  void _reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    setState(() {
      final item = _order.removeAt(oldIndex);
      _order.insert(newIndex, item);
    });
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = _on.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Navigation bar',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Pick the sections you use ($count of ${NavConfig.maxTabs} shown) and drag to reorder. '
            'Home and Settings always stay. Hiding a section here only removes its tab; it stays reachable from Home.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: ReorderableListView.builder(
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              itemCount: _order.length,
              onReorder: _reorder,
              itemBuilder: (context, i) {
                final tab = _order[i];
                final on = _on.contains(tab);
                return Container(
                  key: ValueKey(tab),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: on
                        ? theme.colorScheme.primary.withValues(alpha: 0.08)
                        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListTile(
                    leading: Icon(
                      on ? tab.selectedIcon : tab.icon,
                      color: on ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                    ),
                    title: Text(tab.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(tab.description, style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (tab.isRequired)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(Icons.lock_outline_rounded, size: 18),
                          )
                        else
                          Switch(value: on, onChanged: (v) => _toggle(tab, v)),
                        if (on)
                          ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.drag_indicator_rounded),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            value: NavConfig.prayerEnabled,
            onChanged: (v) async {
              await NavConfig.setPrayerEnabled(v);
              await AppBootstrap.resync(force: true, skipLocation: true);
              if (mounted) setState(() {});
            },
            title: const Text('Prayer features', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text(
              'Prayer card on Home, sunrise/sunset and all prayer reminders. Turn off if you do not need them at all.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }
}
