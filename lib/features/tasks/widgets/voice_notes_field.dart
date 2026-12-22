import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/services/voice_note_service.dart';

/// Records, plays back and deletes a task's voice notes. Hand it the current
/// [voicePaths] and it calls [onChanged] with the new list after each change.
class VoiceNotesField extends StatefulWidget {
  const VoiceNotesField({
    super.key,
    required this.voicePaths,
    required this.onChanged,
  });

  final List<String> voicePaths;
  final ValueChanged<List<String>> onChanged;

  @override
  State<VoiceNotesField> createState() => _VoiceNotesFieldState();
}

class _VoiceNotesFieldState extends State<VoiceNotesField> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;

  bool _recording = false;
  bool _busy = false;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;
  int? _playingIndex;

  @override
  void initState() {
    super.initState();
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingIndex = null);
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

  Future<void> _startRecording() async {
    if (_busy) return;
    setState(() => _busy = true);
    final name = await VoiceNoteService.start();
    if (!mounted) return;
    setState(() => _busy = false);
    if (name == null) {
      Get.snackbar(
        'Microphone unavailable',
        'Allow microphone access to record a voice note.',
      );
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

  Future<void> _stopRecording() async {
    _ticker?.cancel();
    final name = await VoiceNoteService.stop();
    if (!mounted) return;
    setState(() => _recording = false);
    if (name != null) {
      widget.onChanged([...widget.voicePaths, name]);
    }
  }

  Future<void> _cancelRecording() async {
    _ticker?.cancel();
    await VoiceNoteService.cancel();
    if (mounted) setState(() => _recording = false);
  }

  Future<void> _togglePlay(int index) async {
    if (_playingIndex == index) {
      await _player.stop();
      if (mounted) setState(() => _playingIndex = null);
      return;
    }
    final path = await VoiceNoteService.pathFor(widget.voicePaths[index]);
    await _player.stop();
    await _player.play(DeviceFileSource(path));
    if (mounted) setState(() => _playingIndex = index);
  }

  Future<void> _delete(int index) async {
    final name = widget.voicePaths[index];
    if (_playingIndex == index) {
      await _player.stop();
      _playingIndex = null;
    }
    await VoiceNoteService.deleteFile(name);
    final next = [...widget.voicePaths]..removeAt(index);
    widget.onChanged(next);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < widget.voicePaths.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _togglePlay(i),
                  icon: Icon(
                    _playingIndex == i
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_fill_rounded,
                    color: theme.colorScheme.primary,
                    size: 32,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Voice note ${i + 1}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _delete(i),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
        if (_recording)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadius.full),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const _PulsingDot(),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Recording  ${_fmt(_elapsed)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _cancelRecording,
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: _stopRecording,
                  icon: const Icon(Icons.stop_rounded, size: 18),
                  label: const Text('Stop'),
                ),
              ],
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: _busy ? null : _startRecording,
            icon: const Icon(Icons.mic_rounded),
            label: Text(
              widget.voicePaths.isEmpty
                  ? 'Record a voice note'
                  : 'Add another voice note',
            ),
          ),
      ],
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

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
        decoration: const BoxDecoration(
          color: AppColors.error,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
