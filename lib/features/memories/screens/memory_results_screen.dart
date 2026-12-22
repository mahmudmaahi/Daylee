import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/widgets/app_global_header.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/memories_controller.dart';
import '../models/memory_item.dart';
import '../widgets/memory_card.dart';
import 'memory_detail_screen.dart';

/// Pushes a titled list of memories (used for a category, a tag, or a day).
Future<void> openMemoryResults(
  BuildContext context, {
  required String title,
  required List<MemoryItem> items,
}) {
  return Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => _MemoryResultsScreen(title: title, items: items),
  ));
}

void openMemoryDetail(BuildContext context, String id) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => MemoryDetailScreen(id: id)),
  );
}

class _MemoryResultsScreen extends StatelessWidget {
  const _MemoryResultsScreen({required this.title, required this.items});
  final String title;
  final List<MemoryItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppGlobalHeader(title: title),
      body: items.isEmpty
          ? const _EmptyNote(text: 'Nothing here yet.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (_, i) => MemoryCard(
                item: items[i],
                onTap: () => openMemoryDetail(context, items[i].id),
              ),
            ),
    );
  }
}

/// Full-screen live search over all memories.
class MemorySearchScreen extends StatefulWidget {
  const MemorySearchScreen({super.key});

  @override
  State<MemorySearchScreen> createState() => _MemorySearchScreenState();
}

class _MemorySearchScreenState extends State<MemorySearchScreen> {
  final _input = TextEditingController();
  MemoriesController get _c => Get.find<MemoriesController>();

  @override
  void initState() {
    super.initState();
    _c.query.value = '';
  }

  @override
  void dispose() {
    _c.query.value = '';
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _input,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search memories',
            border: InputBorder.none,
          ),
          onChanged: (v) => _c.query.value = v,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_rounded),
            onPressed: () {
              _input.clear();
              _c.query.value = '';
            },
          ),
        ],
      ),
      body: Obx(() {
        final results = _c.visible;
        if (_c.query.value.trim().isEmpty) {
          return const _EmptyNote(text: 'Search by title, place, tag or category.');
        }
        if (results.isEmpty) {
          return const _EmptyNote(text: 'No memories match that.');
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          itemCount: results.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (_, i) => MemoryCard(
            item: results[i],
            onTap: () => openMemoryDetail(context, results[i].id),
          ),
        );
      }),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.inkSoft)),
      ),
    );
  }
}
