import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../common/widgets/app_global_header.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/services/memory_category_service.dart';
import '../../../data/services/memory_media_service.dart';
import '../controllers/memories_controller.dart';
import '../models/memory_item.dart';
import '../widgets/memory_calendar.dart';
import '../widgets/memory_card.dart';
import 'memory_editor.dart';
import 'memory_results_screen.dart';

enum _MemView { feed, calendar, map }

/// Memories home: On This Day, a Feed/Calendar/Map switch, categories,
/// favorites and the recent feed.
class MemoriesScreen extends StatefulWidget {
  const MemoriesScreen({super.key});

  @override
  State<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends State<MemoriesScreen> {
  _MemView _view = _MemView.feed;
  MemoriesController get _c => Get.find<MemoriesController>();

  void _add() => showMemoryEditor(context);
  void _open(String id) => openMemoryDetail(context, id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppGlobalHeader(
        title: 'Memories',
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const MemorySearchScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: Obx(() {
        final all = _c.recent;
        if (all.isEmpty) return _empty(context);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            _onThisDay(),
            _viewToggle(),
            const SizedBox(height: 16),
            if (_view == _MemView.feed) ...[
              _categories(),
              _favorites(),
              _sectionTitle('Recent'),
              const SizedBox(height: 10),
              for (final m in all) ...[
                MemoryCard(item: m, onTap: () => _open(m.id)),
                const SizedBox(height: 14),
              ],
            ] else if (_view == _MemView.calendar)
              MemoryCalendar(
                items: all,
                onSelectDay: (day) => openMemoryResults(
                  context,
                  title: DateFormat('d MMM yyyy').format(day),
                  items: _c.onDay(day),
                ),
              )
            else
              _mapPlaceholder(),
          ],
        );
      }),
    );
  }

  // ── Sections ────────────────────────────────────────────────

  Widget _onThisDay() {
    final items = _c.onThisDay();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('On this day'),
        const SizedBox(height: 10),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 220,
              child: MemoryCard(
                  item: items[i], height: 150, onTap: () => _open(items[i].id)),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _viewToggle() {
    Widget seg(String label, IconData icon, _MemView v) {
      final on = _view == v;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _view = v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: on ? AppColors.ink : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 16, color: on ? Colors.white : AppColors.inkSoft),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        color: on ? Colors.white : AppColors.inkSoft,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          seg('Feed', Icons.view_agenda_outlined, _MemView.feed),
          seg('Calendar', Icons.calendar_month_outlined, _MemView.calendar),
          seg('Map', Icons.map_outlined, _MemView.map),
        ],
      ),
    );
  }

  Widget _categories() {
    final cats = [
      for (final c in MemoryCategoryService.all())
        if (_c.countFor(c) > 0) c,
    ];
    if (cats.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Categories'),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = cats[i];
              return ActionChip(
                avatar: Icon(MemoryCategoryService.icon(c), size: 18),
                label: Text('${MemoryCategoryService.label(c)} · ${_c.countFor(c)}'),
                onPressed: () => openMemoryResults(
                  context,
                  title: MemoryCategoryService.label(c),
                  items: _c.byCategory(c),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _favorites() {
    final favs = _c.favorites;
    if (favs.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Favorites'),
        const SizedBox(height: 10),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: favs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 220,
              child: MemoryCard(
                  item: favs[i], height: 150, onTap: () => _open(favs[i].id)),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _mapPlaceholder() {
    final located = _c.withLocation;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.sage.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(Icons.map_rounded, size: 44, color: AppColors.primary),
          const SizedBox(height: 12),
          Text('Map view is coming soon',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            located.isEmpty
                ? 'Add a location to a memory and it will show here.'
                : '${located.length} memories have a location. Open one to see it in Maps.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.inkSoft),
          ),
          if (located.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final m in located.take(6))
                  ActionChip(
                    avatar: _miniThumb(m),
                    label: Text(m.place.isNotEmpty ? m.place : m.title,
                        overflow: TextOverflow.ellipsis),
                    onPressed: () => _open(m.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniThumb(MemoryItem m) {
    final cover = m.media.firstOrNull;
    if (cover == null || cover.isVideo || kIsWeb) {
      return const Icon(Icons.place_rounded, size: 18);
    }
    return ClipOval(
      child: Image.file(
        File(MemoryMediaService.pathOf(cover)),
        width: 22,
        height: 22,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.place_rounded, size: 18),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800, color: AppColors.ink),
      );

  Widget _empty(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_rounded,
                size: 64, color: AppColors.ink.withValues(alpha: 0.3)),
            const SizedBox(height: 18),
            Text('Keep your moments', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Photos, places and a few words — the small things worth remembering.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add your first memory'),
            ),
          ],
        ),
      ),
    );
  }
}
