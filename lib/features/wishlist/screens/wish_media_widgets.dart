import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/wish_item.dart';

/// A picture (or a video poster) for a wish, from the app's own media folder.
class WishThumb extends StatelessWidget {
  const WishThumb({
    super.key,
    required this.path,
    required this.media,
    this.size = 72,
    this.radius = 18,
    this.fit = BoxFit.cover,
  });

  final String path;
  final WishMedia? media;
  final double size;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget placeholder(IconData icon) => Container(
      color: theme.colorScheme.primary.withValues(alpha: 0.10),
      child: Icon(icon, color: theme.colorScheme.primary, size: size * 0.4),
    );

    Widget child;
    final m = media;
    if (m == null || kIsWeb) {
      child = placeholder(Icons.card_giftcard_rounded);
    } else if (m.isVideo) {
      child = Stack(
        fit: StackFit.expand,
        children: [
          placeholder(Icons.videocam_rounded),
          Center(
            child: Icon(
              Icons.play_circle_fill_rounded,
              color: theme.colorScheme.primary,
              size: size * 0.5,
            ),
          ),
        ],
      );
    } else {
      child = Image.file(
        File(path),
        fit: fit,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, _, _) => placeholder(Icons.broken_image_outlined),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: size, height: size, child: child),
    );
  }
}

/// Inline video player with a tap-to-play overlay.
class WishVideoPlayer extends StatefulWidget {
  const WishVideoPlayer({super.key, required this.path});

  final String path;

  @override
  State<WishVideoPlayer> createState() => _WishVideoPlayerState();
}

class _WishVideoPlayerState extends State<WishVideoPlayer> {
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
      c.setLooping(true);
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
      onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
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
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 38),
            ),
          ),
        ],
      ),
    );
  }
}
