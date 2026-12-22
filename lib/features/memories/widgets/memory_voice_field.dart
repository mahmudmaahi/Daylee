import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/services/voice_note_service.dart';

/// Records / plays a single voice note for a memory. Unlike the multi-clip
/// tasks field, this NEVER deletes a file from disk — it only reports the
/// current filename (or null) via [onChanged]. The editor decides what to
/// delete, and only after a successful save, so a persisted recording is
/// never lost on cancel.
class MemoryVoiceField extends StatefulWidget {
  const MemoryVoiceField({
    super.key,
    required this.fileName,
    required this.onChanged,
  });

  final String? fileName;
  final ValueChanged<String?> onChanged;

  @override
  State<MemoryVoiceField> createState() => _MemoryVoiceFieldState();
}

class _MemoryVoiceFieldState extends State<MemoryVoiceField> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;

  bool _recording = false;
  bool _busy = false;
  bool _playing = false;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    if (_recording) VoiceNoteService.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() => _busy = true);
    final name = await VoiceNoteService.start();
    if (!mounted) return;
    setState(() => _busy = false);
    if (name == null) {
      Get.snackbar('Microphone unavailable',
          'Allow microphone access to record a voice note.');
      return;
    }
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
    });
  }

  Future<void> _stop() async {
    _ticker?.cancel();
    final name = await VoiceNoteService.stop();
    if (!mounted) return;
    setState(() => _recording = false);
    if (name != null) widget.onChanged(name); // editor tracks it; no delete
  }

  Future<void> _cancel() async {
    _ticker?.cancel();
    await VoiceNoteService.cancel();
    if (mounted) setState(() => _recording = false);
  }

  Future<void> _togglePlay() async {
    final name = widget.fileName;
    if (name == null) return;
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    final path = await VoiceNoteService.pathFor(name);
    await _player.stop();
    await _player.play(DeviceFileSource(path));
    if (mounted) setState(() => _playing = true);
  }

  Future<void> _remove() async {
    if (_playing) {
      await _player.stop();
      _playing = false;
    }
    widget.onChanged(null); // editor cleans the file up at save/cancel time
  }

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_recording) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const _Dot(),
            const SizedBox(width: 10),
            Text('Recording  ${_fmt(_elapsed)}',
                style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700, color: AppColors.error)),
            const Spacer(),
            TextButton(onPressed: _cancel, child: const Text('Cancel')),
            const SizedBox(width: 4),
            FilledButton.icon(
              onPressed: _stop,
              icon: const Icon(Icons.stop_rounded, size: 18),
              label: const Text('Stop'),
            ),
          ],
        ),
      );
    }

    if (widget.fileName != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: _togglePlay,
              icon: Icon(
                  _playing
                      ? Icons.stop_circle_rounded
                      : Icons.play_circle_fill_rounded,
                  color: AppColors.primary,
                  size: 32),
            ),
            const Expanded(child: Text('Voice note')),
            TextButton.icon(
              onPressed: _busy ? null : _start,
              icon: const Icon(Icons.mic_rounded, size: 18),
              label: const Text('Replace'),
            ),
            IconButton(
              tooltip: 'Remove',
              visualDensity: VisualDensity.compact,
              onPressed: _remove,
              icon: Icon(Icons.delete_outline_rounded,
                  color: theme.colorScheme.error),
            ),
          ],
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: _busy ? null : _start,
      icon: const Icon(Icons.mic_rounded),
      label: const Text('Record a voice note'),
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot();
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1).animate(_c),
      child: Container(
        width: 12,
        height: 12,
        decoration:
            const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
      ),
    );
  }
}
