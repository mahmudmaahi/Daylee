import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/widgets/daylee_sun_clock.dart';
import '../../../core/app_info.dart';
import '../../../data/services/update_service.dart';

/// Checks for a newer version. With [silent] nothing is shown unless an
/// update exists (used for the automatic once-a-day check).
Future<UpdateState> checkForUpdates(
  BuildContext context, {
  bool silent = false,
}) async {
  UpdateInfo? info;
  try {
    info = await UpdateService.check();
  } catch (_) {
    if (!silent) {
      Get.snackbar(
        'Could not check',
        'Check your internet connection and try again.',
      );
    }
    return UpdateState.failed;
  }
  if (info == null) {
    if (!silent) {
      Get.snackbar('You are up to date', 'DayLee ${AppInfo.versionLabel} is the latest version.');
    }
    return UpdateState.upToDate;
  }
  if (!context.mounted) return UpdateState.available;
  await showUpdateDialog(context, info);
  return UpdateState.available;
}

/// "Update DayLee?" prompt, then download with progress, then hand over to
/// Android's installer. Installing over the old app keeps all data.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.system_update_rounded, size: 36),
      title: Text('Update to ${info.label}?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You have ${AppInfo.versionLabel}.'
              '${info.sizeLabel.isEmpty ? '' : ' The download is ${info.sizeLabel}.'}',
            ),
            const SizedBox(height: 10),
            const Text(
              'Your wallets, wishes, reminders and settings stay exactly as they are.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            if (info.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text("What's new", style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                info.notes.length > 600 ? '${info.notes.substring(0, 600)}…' : info.notes,
                style: Theme.of(d).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(d).pop(false),
          child: const Text('Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(d).pop(true),
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
          child: const Text('Update'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  await _downloadAndInstall(context, info);
}

Future<void> _downloadAndInstall(BuildContext context, UpdateInfo info) async {
  final progress = ValueNotifier<double>(0);
  final phase = ValueNotifier<int>(0); // 0 downloading, 1 handing over

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (d) => PopScope(
      canPop: false,
      child: _UpdatingDialog(progress: progress, phase: phase, info: info),
    ),
  );

  File? apk;
  try {
    apk = await UpdateService.download(
      info,
      onProgress: (v) => progress.value = v,
    );
  } catch (_) {
    apk = null;
  }

  if (apk == null) {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    Get.snackbar('Download failed', 'Check your connection and try again.');
    return;
  }
  progress.value = 1;
  phase.value = 1;
  await Future<void>.delayed(const Duration(milliseconds: 900));
  if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  final opened = await UpdateService.install(apk);
  if (!opened && context.mounted) {
    await _showInstallHelp(context);
  }
}

/// Shown when Android won't open the installer — almost always because DayLee
/// isn't yet allowed to install apps. Walks the user through enabling it.
Future<void> _showInstallHelp(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.shield_outlined, size: 34),
      title: const Text('One quick permission'),
      content: const Text(
        'Android needs your OK to install an update from DayLee.\n\n'
        'When the system asks, choose "Settings" and turn on '
        '"Allow from this source", then tap back — the update continues.\n\n'
        'If nothing opened, go to Settings → Apps → DayLee → '
        '"Install unknown apps" and allow it, then tap Update again.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(d).pop(),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}

/// The updating screen: the DayLee mark rises as the download fills, with a
/// ring, a live percentage and what is happening.
class _UpdatingDialog extends StatelessWidget {
  const _UpdatingDialog({
    required this.progress,
    required this.phase,
    required this.info,
  });

  final ValueNotifier<double> progress;
  final ValueNotifier<int> phase;
  final UpdateInfo info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, v, _) => ValueListenableBuilder<int>(
            valueListenable: phase,
            builder: (_, ph, _) {
              final done = ph == 1;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 132,
                          height: 132,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: v),
                            duration: const Duration(milliseconds: 250),
                            builder: (_, t, _) => CircularProgressIndicator(
                              value: v <= 0 ? null : t,
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
                            ),
                          ),
                        ),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: v),
                          duration: const Duration(milliseconds: 250),
                          builder: (_, t, _) => DayleeSunClock(size: 82, progress: t),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      done ? 'Almost there' : 'Updating DayLee',
                      key: ValueKey(done),
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    done
                        ? 'Tap "Update" on the Android screen that opens next. Your data stays.'
                        : v <= 0
                              ? 'Starting download…'
                              : 'Downloading ${info.label} · ${(v * 100).round()}%'
                                    '${info.sizeLabel.isEmpty ? '' : ' of ${info.sizeLabel}'}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
