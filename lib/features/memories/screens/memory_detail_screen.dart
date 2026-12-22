import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/security/app_lock_policy.dart';
import '../../../data/services/memory_category_service.dart';
import '../../../data/services/memory_media_service.dart';
import '../../../data/services/place_search_service.dart';
import '../../../data/services/voice_note_service.dart';
import '../controllers/memories_controller.dart';
import '../models/memory_item.dart';
import 'memory_editor.dart';
import '../widgets/memory_media.dart';

class MemoryDetailScreen extends StatelessWidget {
  const MemoryDetailScreen({super.key, required this.id});
  final String id;

  MemoriesController get _c => Get.find<MemoriesController>();

  Future<void> _openMaps(BuildContext context, MemoryItem m) async {
    if (!m.hasLocation) return;
    final uri = Uri.parse(mapsUri(m.lat!, m.lon!));
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) _notify(context, 'Could not open Maps');
    } catch (_) {
      if (context.mounted) _notify(context, 'Could not open Maps');
    }
  }

  void _notify(BuildContext context, String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _share(BuildContext context, MemoryItem m) async {
    final buf = StringBuffer(m.title);
    buf.write('\n${DateFormat('EEE, d MMM yyyy').format(m.moment)}');
    if (m.place.isNotEmpty) buf.write('\n📍 ${m.place}');
    if (m.description.isNotEmpty) buf.write('\n\n${m.description}');
    final files = [
      for (final media in m.media)
        XFile(MemoryMediaService.pathOf(media)),
    ];
    AppLockPolicy.expectExternal();
    try {
      await SharePlus.instance.share(ShareParams(
        text: buf.toString(),
        files: files,
        subject: m.title,
      ));
    } catch (_) {
      if (context.mounted) _notify(context, 'Could not share this memory');
    }
  }

  Future<void> _confirmDelete(BuildContext context, MemoryItem m) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete memory?'),
        content: const Text(
            'This removes the memory and its photos, video and voice note.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) {
      await _c.delete(m.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final m = _c.byId(id);
      if (m == null) {
        return const Scaffold(
          body: Center(child: Text('This memory is no longer here.')),
        );
      }
      return Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: m.favorite ? 'Unfavorite' : 'Favorite',
              icon: Icon(
                  m.favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: m.favorite ? AppColors.accentPink : null),
              onPressed: () => _c.toggleFavorite(m.id),
            ),
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showMemoryEditor(context, edit: m),
            ),
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => _share(context, m),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _confirmDelete(context, m),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            if (m.media.isNotEmpty) MemoryGallery(media: m.media),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.title,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.event_rounded,
                          size: 16, color: AppColors.inkSoft),
                      const SizedBox(width: 6),
                      Text(
                        DateFormat('EEE, d MMM yyyy · h:mm a').format(m.moment),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Chip(
                        avatar: Icon(MemoryCategoryService.icon(m.category),
                            size: 18),
                        label: Text(MemoryCategoryService.label(m.category)),
                      ),
                      if (m.place.isNotEmpty || m.hasLocation)
                        ActionChip(
                          avatar: const Icon(Icons.place_rounded, size: 18),
                          label: Text(
                              m.place.isNotEmpty ? m.place : 'Open in Maps',
                              overflow: TextOverflow.ellipsis),
                          onPressed: () => _openMaps(context, m),
                        ),
                    ],
                  ),
                  if (m.rating != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(
                            m.rating! >= i
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: AppColors.accentPink,
                            size: 22,
                          ),
                      ],
                    ),
                  ],
                  if (m.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(m.description, style: theme.textTheme.bodyLarge),
                  ],
                  if (m.tags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in m.tags)
                          Chip(
                            label: Text('#$t'),
                            backgroundColor:
                                AppColors.ink.withValues(alpha: 0.05),
                          ),
                      ],
                    ),
                  ],
                  if (m.voicePath != null && m.voicePath!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _VoicePlayer(fileName: m.voicePath!),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// A single play/stop control for a memory's voice note.
class _VoicePlayer extends StatefulWidget {
  const _VoicePlayer({required this.fileName});
  final String fileName;

  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    final path = await VoiceNoteService.pathFor(widget.fileName);
    await _player.play(DeviceFileSource(path));
    if (mounted) setState(() => _playing = true);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _toggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(_playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: AppColors.primary),
            const SizedBox(width: 10),
            Text(_playing ? 'Playing voice note…' : 'Play voice note'),
          ],
        ),
      ),
    );
  }
}
