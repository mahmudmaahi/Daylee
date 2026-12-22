import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/services/voice_note_service.dart';
import '../controllers/tasks_controller.dart';

/// A one-tap voice capture: record a thought and it becomes a task instantly.
Future<void> showQuickVoiceCapture(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _QuickVoiceSheet(),
  );
}

class _QuickVoiceSheet extends StatefulWidget {
  const _QuickVoiceSheet();

  @override
  State<_QuickVoiceSheet> createState() => _QuickVoiceSheetState();
}

class _QuickVoiceSheetState extends State<_QuickVoiceSheet> {
  bool _recording = false;
  bool _busy = false;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;
  String? _name;

  @override
  void dispose() {
    _ticker?.cancel();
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
      Get.snackbar(
        'Microphone unavailable',
        'Allow microphone access to record a voice note.',
      );
      return;
    }
    _name = name;
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
    });
  }

  Future<void> _stopAndSave() async {
    _ticker?.cancel();
    final name = await VoiceNoteService.stop();
    if (!mounted) return;
    setState(() => _recording = false);
    final saved = name ?? _name;
    if (saved == null) {
      Navigator.of(context).maybePop();
      return;
    }
    final now = DateTime.now();
    final stamp = TimeOfDay.fromDateTime(now).format(context);
    await Get.find<TasksController>().add(
      title: 'Voice note · $stamp',
      voicePaths: [saved],
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    Get.snackbar('Saved to Tasks', 'Your voice note is waiting in Tasks.');
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _recording ? AppColors.error : theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _recording ? 'Listening…' : 'Quick voice note',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _recording
                ? _fmt(_elapsed)
                : 'Capture a thought now — it becomes a task.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: _recording ? AppColors.error : theme.hintColor,
              fontWeight: _recording ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          GestureDetector(
            onTap: _recording ? _stopAndSave : _start,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
              ),
              child: Icon(
                _recording ? Icons.stop_rounded : Icons.mic_rounded,
                size: 48,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            _recording ? 'Tap to stop & save' : 'Tap to start',
            style: theme.textTheme.labelLarge?.copyWith(color: theme.hintColor),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
