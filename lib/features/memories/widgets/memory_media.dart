import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/security/app_lock_policy.dart';
import '../../../data/services/memory_media_service.dart';
import '../models/memory_item.dart';

/// A photo (or video poster) tile from the app's memories folder.
class MemoryThumb extends StatelessWidget {
  const MemoryThumb({
    super.key,
    required this.path,
    required this.media,
    this.size = 72,
    this.radius = 16,
    this.fit = BoxFit.cover,
  });

  final String path;
  final MemoryMedia? media;
  final double size;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget placeholder(IconData icon) => Container(
          color: AppColors.ink.withValues(alpha: 0.08),
          child: Icon(icon, color: AppColors.inkSoft, size: size * 0.4),
        );

    Widget child;
    final m = media;
    if (m == null || kIsWeb) {
      child = placeholder(Icons.photo_outlined);
    } else if (m.isVideo) {
      child = Stack(
        fit: StackFit.expand,
        children: [
          placeholder(Icons.videocam_rounded),
          Center(
            child: Icon(Icons.play_circle_fill_rounded,
                color: Colors.white.withValues(alpha: 0.92), size: size * 0.45),
          ),
        ],
      );
    } else {
      child = Image.file(
        File(path),
        fit: fit,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, __, ___) => placeholder(Icons.broken_image_outlined),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: size, height: size, child: child),
    );
  }
}

/// A swipeable full-width gallery of a memory's media, used on the detail
/// screen. Photos fill; videos play inline on tap.
class MemoryGallery extends StatefulWidget {
  const MemoryGallery({super.key, required this.media, this.height = 320});

  final List<MemoryMedia> media;
  final double height;

  @override
  State<MemoryGallery> createState() => _MemoryGalleryState();
}

class _MemoryGalleryState extends State<MemoryGallery> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.media.isEmpty) {
      return Container(
        height: widget.height,
        color: AppColors.ink.withValues(alpha: 0.06),
        child: Icon(Icons.auto_stories_rounded,
            size: 56, color: AppColors.ink.withValues(alpha: 0.3)),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _page,
            itemCount: widget.media.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final m = widget.media[i];
              final path = MemoryMediaService.pathOf(m);
              if (m.isVideo) return _MemoryVideo(path: path);
              if (kIsWeb) {
                return Container(color: AppColors.ink.withValues(alpha: 0.06));
              }
              return Image.file(
                File(path),
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.broken_image_outlined, size: 48)),
              );
            },
          ),
        ),
        if (widget.media.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.media.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? AppColors.ink
                          : AppColors.ink.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MemoryVideo extends StatefulWidget {
  const _MemoryVideo({required this.path});
  final String path;

  @override
  State<_MemoryVideo> createState() => _MemoryVideoState();
}

class _MemoryVideoState extends State<_MemoryVideo> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _failed = true;
      return;
    }
    final c = VideoPlayerController.file(File(widget.path));
    _c = c;
    c.initialize().then((_) {
      if (mounted) setState(() {});
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed || c == null) {
      return const Center(child: Icon(Icons.videocam_off_rounded, size: 48));
    }
    if (!c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return GestureDetector(
      onTap: () =>
          setState(() => c.value.isPlaying ? c.pause() : c.play()),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
                aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
          ),
          AnimatedOpacity(
            opacity: c.value.isPlaying ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 38),
            ),
          ),
        ],
      ),
    );
  }
}

/// Picks and shows the media for the editor. Thumbnails with a remove badge,
/// plus an "add" tile that offers gallery / camera / video.
class MemoryMediaPickerField extends StatefulWidget {
  const MemoryMediaPickerField({
    super.key,
    required this.media,
    required this.onChanged,
  });

  final List<MemoryMedia> media;
  final ValueChanged<List<MemoryMedia>> onChanged;

  @override
  State<MemoryMediaPickerField> createState() => _MemoryMediaPickerFieldState();
}

class _MemoryMediaPickerFieldState extends State<MemoryMediaPickerField> {
  final _picker = ImagePicker();
  late final List<MemoryMedia> _media = [...widget.media];
  bool _busy = false;

  void _emit() => widget.onChanged(List.unmodifiable(_media));

  Future<void> _addPhotos() async {
    AppLockPolicy.expectExternal();
    final picked = await _picker.pickMultiImage(imageQuality: 85, maxWidth: 1800);
    await _importAll(picked, isVideo: false);
  }

  Future<void> _takePhoto() async {
    AppLockPolicy.expectExternal();
    final f = await _picker.pickImage(
        source: ImageSource.camera, imageQuality: 85, maxWidth: 1800);
    if (f != null) await _importAll([f], isVideo: false);
  }

  Future<void> _addVideo() async {
    AppLockPolicy.expectExternal();
    final f = await _picker.pickVideo(
        source: ImageSource.gallery, maxDuration: const Duration(minutes: 5));
    if (f != null) await _importAll([f], isVideo: true);
  }

  Future<void> _importAll(List<XFile> files, {required bool isVideo}) async {
    if (files.isEmpty) return;
    setState(() => _busy = true);
    for (final f in files) {
      final m = await MemoryMediaService.import(f.path, isVideo: isVideo);
      if (m != null) _media.add(m);
    }
    if (mounted) setState(() => _busy = false);
    _emit();
  }

  void _remove(int i) {
    setState(() => _media.removeAt(i));
    _emit();
  }

  Future<void> _addSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose photos'),
              onTap: () => Navigator.pop(ctx, 'photos'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const Text('Add a video'),
              onTap: () => Navigator.pop(ctx, 'video'),
            ),
          ],
        ),
      ),
    );
    switch (choice) {
      case 'photos':
        await _addPhotos();
      case 'camera':
        await _takePhoto();
      case 'video':
        await _addVideo();
    }
  }

  @override
  Widget build(BuildContext context) {
    const tile = 84.0;
    return SizedBox(
      height: tile,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          GestureDetector(
            onTap: _busy ? null : _addSheet,
            child: Container(
              width: tile,
              height: tile,
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.ink.withValues(alpha: 0.15)),
              ),
              child: _busy
                  ? const Center(
                      child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2)))
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined,
                            color: AppColors.inkSoft, size: 26),
                        const SizedBox(height: 4),
                        Text('Add',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.inkSoft)),
                      ],
                    ),
            ),
          ),
          for (var i = 0; i < _media.length; i++)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Stack(
                children: [
                  MemoryThumb(
                    media: _media[i],
                    path: MemoryMediaService.pathOf(_media[i]),
                    size: tile,
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: GestureDetector(
                      onTap: () => _remove(i),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
