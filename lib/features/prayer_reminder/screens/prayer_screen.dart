
import 'package:flutter/material.dart';
import '../../../common/widgets/elastic_refresh.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../common/widgets/app_card.dart';
import '../../../common/widgets/app_global_header.dart';
import '../../../common/widgets/app_sheet.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/services/location_service.dart';
import '../../../data/services/prayer_times_service.dart';
import '../controllers/prayer_controller.dart';
import '../models/prayer_schedule.dart';
import '../widgets/mosque_scene.dart';

class PrayerScreen extends GetView<PrayerController> {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppGlobalHeader(title: 'Prayers'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ReminderEditor.open(context),
        icon: const Icon(Icons.add_alert_rounded),
        label: const Text('Reminder'),
      ),
      body: SafeArea(
        bottom: false,
        child: ElasticRefresh(
          onRefresh: () async {
            controller.refreshTimes();
            await controller.syncNotifications();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              MediaQuery.paddingOf(context).bottom + 72,
            ),
            children: [
              _Hero(controller: controller),
              const SizedBox(height: AppSpacing.sm),
              _DatePill(controller: controller),
              const SizedBox(height: AppSpacing.md),
              _HealthCard(controller: controller),
              _TimesSection(controller: controller),
              const SizedBox(height: AppSpacing.lg),
              _OtherPrayersSection(controller: controller),
              const SizedBox(height: AppSpacing.lg),
              _ForbiddenSection(controller: controller),
              const SizedBox(height: AppSpacing.lg),
              _CustomSection(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      controller.nowMs.value;
      final status = controller.status;
      final current = status.current;
      final next = status.next;
      final timeFmt = DateFormat.jm();
      final muted = controller.muteAllReminders.value;
      final headline = current ?? next;
      final left = current != null
          ? status.remaining
          : next?.time.difference(status.now);

      final rangeText = current != null
          ? '${timeFmt.format(current.time)} – ${timeFmt.format(status.windowEnd)}'
          : (next != null ? 'begins ${timeFmt.format(next.time)}' : '');
      final rakat = headline == null ? 0 : _rakatFor(headline.key);

      return Container(
        height: 342,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: AppColors.softElevation,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            MosqueScene(
              prayer: headline?.key,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            // Scrim for text legibility (top + bottom).
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.26),
                    Colors.black.withValues(alpha: 0.02),
                    Colors.black.withValues(alpha: 0.30),
                  ],
                  stops: const [0, 0.5, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Now',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.onHero.withValues(alpha: 0.85),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Spacer(),
                      if (rakat > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            '$rakat Rakat',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.onHero,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      _HeroIcon(
                        icon: muted
                            ? Icons.notifications_off_rounded
                            : Icons.notifications_active_rounded,
                        tooltip: muted ? 'Unmute' : 'Mute all',
                        onTap: () => controller.setMuteAll(!muted),
                      ),
                      _HeroIcon(
                        icon: Icons.tune_rounded,
                        tooltip: 'Prayer settings',
                        onTap: () => _PrayerSettingsSheet.open(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (headline != null)
                    Text(
                      headline.name,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (rangeText.isNotEmpty)
                    Text(
                      rangeText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.onHero.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const Spacer(),
                  if (headline != null)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.30),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              current != null
                                  ? 'Next · ${status.windowLabel}'
                                  : 'Next prayer',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _hms(left),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 42,
                                height: 1.05,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Spacer(),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_rounded,
                        size: 16,
                        color: AppColors.onHero,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          controller.locationLabel.value,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.onHero.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (controller.usingDefaultLocation.value)
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.prayerGlow,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () => _useLocation(context),
                          child: const Text('Use my location'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _useLocation(BuildContext context) async {
    final access = await controller.useMyLocation();
    switch (access) {
      case LocationAccess.granted || LocationAccess.off:
        Get.snackbar('Location updated', 'Prayer times now match where you are.');
      case LocationAccess.serviceDisabled:
        Get.snackbar('Location is off', 'Turn on location services and retry.');
      case LocationAccess.denied:
        Get.snackbar('Permission needed', 'Allow location to calculate exact times.');
      case LocationAccess.deniedForever:
        await LocationService.openSettings();
    }
  }

  static String _hms(Duration? d) {
    final total = (d?.inSeconds ?? 0) < 0 ? 0 : (d?.inSeconds ?? 0);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(total ~/ 3600)}:${two((total % 3600) ~/ 60)}:${two(total % 60)}';
  }

}

// ── Hero helpers ──────────────────────────────────────────────

int _rakatFor(PrayerKey key) {
  switch (key) {
    case PrayerKey.fajr:
      return 2;
    case PrayerKey.dhuhr:
      return 4;
    case PrayerKey.asr:
      return 4;
    case PrayerKey.maghrib:
      return 3;
    case PrayerKey.isha:
      return 4;
    case PrayerKey.sunrise:
    case PrayerKey.sunset:
      return 0;
  }
}

String _arabicFor(PrayerKey key) {
  switch (key) {
    case PrayerKey.fajr:
      return 'صلاة الفجر';
    case PrayerKey.sunrise:
      return 'الشروق';
    case PrayerKey.dhuhr:
      return 'صلاة الظهر';
    case PrayerKey.asr:
      return 'صلاة العصر';
    case PrayerKey.maghrib:
      return 'صلاة المغرب';
    case PrayerKey.sunset:
      return 'الغروب';
    case PrayerKey.isha:
      return 'صلاة العشاء';
  }
}

class _HeroIcon extends StatelessWidget {
  const _HeroIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.onHero, size: 20),
    );
  }
}

// ── Date pill ─────────────────────────────────────────────────

class _DatePill extends StatelessWidget {
  const _DatePill({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.calendar_today_rounded,
            size: 15,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            DateFormat('EEEE, d MMMM yyyy').format(now),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Alerts health ─────────────────────────────────────────────

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final problems = <Widget>[];

      if (!controller.notificationsAllowed.value) {
        problems.add(
          _Problem(
            icon: Icons.notifications_off_rounded,
            text: 'Notifications are blocked, so no reminder can reach you.',
            action: 'Allow',
            onTap: controller.requestNotificationPermission,
          ),
        );
      }
      if (controller.notificationsAllowed.value &&
          !controller.exactAlarmsAllowed.value) {
        problems.add(
          _Problem(
            icon: Icons.alarm_off_rounded,
            text:
                'Allow "Alarms & reminders" so prayer alerts fire exactly on time.',
            action: 'Fix',
            onTap: controller.requestExactAlarms,
          ),
        );
      }
      if (problems.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reminders need attention',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              ...problems,
            ],
          ),
        ),
      );
    });
  }
}

class _Problem extends StatelessWidget {
  const _Problem({
    required this.icon,
    required this.text,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
          FilledButton.tonal(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

// ── Prayer times list ─────────────────────────────────────────

String _fmt(DateTime t) => DateFormat.jm().format(t);

/// The time a prayer's window closes: the next listed time that is strictly
/// later (so a same-minute sunset doesn't zero out Maghrib), wrapping to the
/// next day's first entry for Isha. Non-prayers (sunrise/sunset) get no range.
DateTime? _windowEnd(List<PrayerTimeEntry> times, int i) {
  if (!times[i].key.isPrayer) return null;
  for (int j = i + 1; j < times.length; j++) {
    if (times[j].time.isAfter(times[i].time)) return times[j].time;
  }
  return times.first.time;
}

class _TimesSection extends StatelessWidget {
  const _TimesSection({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      controller.nowMs.value;
      final times = controller.todayTimes;
      final current = controller.status.current;
      final auto = controller.autoEnabled.value;
      final muted = controller.muteAllReminders.value;

      if (!auto) {
        return AppCard(
          child: Text(
            'Calculated prayer times are off. Turn them on in prayer settings.',
            style: theme.textTheme.bodySmall,
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Prayer times'),
          // Master "All notifications" toggle.
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppColors.softElevation,
            ),
            child: Row(
              children: [
                Icon(
                  muted
                      ? Icons.notifications_off_rounded
                      : Icons.notifications_active_rounded,
                  color: muted
                      ? theme.colorScheme.outline
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'All notifications',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Switch.adaptive(
                  value: !muted,
                  onChanged: (v) => controller.setMuteAll(!v),
                ),
              ],
            ),
          ),
          for (int i = 0; i < times.length; i++)
            _PrayerCardRow(
              controller: controller,
              entry: times[i],
              end: _windowEnd(times, i),
              isNext: current != null &&
                  current.key == times[i].key &&
                  current.time.day == times[i].time.day,
            ),
        ],
      );
    });
  }
}

IconData _iconFor(PrayerKey key) {
  switch (key) {
    case PrayerKey.fajr:
      return Icons.wb_twilight_rounded;
    case PrayerKey.sunrise:
      return Icons.wb_sunny_outlined;
    case PrayerKey.dhuhr:
      return Icons.wb_sunny_rounded;
    case PrayerKey.asr:
      return Icons.wb_cloudy_rounded;
    case PrayerKey.maghrib:
      return Icons.nights_stay_outlined;
    case PrayerKey.sunset:
      return Icons.wb_twilight_rounded;
    case PrayerKey.isha:
      return Icons.dark_mode_rounded;
  }
}

class _PrayerCardRow extends StatelessWidget {
  const _PrayerCardRow({
    required this.controller,
    required this.entry,
    required this.end,
    required this.isNext,
  });

  final PrayerController controller;
  final PrayerTimeEntry entry;
  final DateTime? end;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passed = controller.isPast(entry);
    final isPrayer = entry.key.isPrayer;
    final primary = theme.colorScheme.primary;
    final dim = passed && !isNext;
    final remind = controller.remindFor(entry.key);
    final value = end != null ? '${_fmt(entry.time)} – ${_fmt(end!)}' : _fmt(entry.time);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.softElevation,
        border: isNext
            ? Border.all(color: primary.withValues(alpha: 0.6), width: 1.5)
            : null,
      ),
      child: Opacity(
        opacity: dim ? 0.55 : 1,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isPrayer
                    ? primary.withValues(alpha: isNext ? 0.16 : 0.08)
                    : theme.colorScheme.onSurface.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconFor(entry.key),
                size: 20,
                color: isPrayer
                    ? primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isNext ? primary : null,
                    ),
                  ),
                  Text(
                    _arabicFor(entry.key),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              value,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isNext ? primary : theme.colorScheme.onSurface,
              ),
            ),
            if (isPrayer)
              IconButton(
                tooltip: remind ? 'Reminder on' : 'Reminder off',
                visualDensity: VisualDensity.compact,
                onPressed: () => controller.setRemind(entry.key, !remind),
                icon: Icon(
                  remind
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  size: 20,
                  color: remind ? primary : theme.colorScheme.outline,
                ),
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

// ── Other prayers (derived) ───────────────────────────────────

class _OtherPrayersSection extends StatelessWidget {
  const _OtherPrayersSection({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      controller.nowMs.value;
      if (!controller.autoEnabled.value) return const SizedBox.shrink();
      final map = {for (final e in controller.todayTimes) e.key: e.time};
      final fajr = map[PrayerKey.fajr];
      final sunrise = map[PrayerKey.sunrise];
      final dhuhr = map[PrayerKey.dhuhr];
      final maghrib = map[PrayerKey.maghrib];
      if (fajr == null ||
          sunrise == null ||
          dhuhr == null ||
          maghrib == null) {
        return const SizedBox.shrink();
      }
      final zawal = dhuhr.subtract(const Duration(minutes: 6));
      final ishraqStart = sunrise.add(const Duration(minutes: 15));
      final chashtStart = sunrise.add(
        Duration(minutes: (zawal.difference(sunrise).inMinutes * 0.6).round()),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Other prayers'),
          _InfoTimeRow(
            icon: Icons.bedtime_outlined,
            iconColor: AppColors.info,
            title: 'Tahajjud ends',
            value: _fmt(fajr),
          ),
          _InfoTimeRow(
            icon: Icons.ramen_dining_outlined,
            iconColor: AppColors.warning,
            title: 'Sehri ends',
            value: _fmt(fajr),
          ),
          _InfoTimeRow(
            icon: Icons.wb_twilight_rounded,
            iconColor: AppColors.accentPink,
            title: 'Ishraq',
            value: '${_fmt(ishraqStart)} – ${_fmt(zawal)}',
          ),
          _InfoTimeRow(
            icon: Icons.light_mode_outlined,
            iconColor: AppColors.warning,
            title: 'Chasht (Duha)',
            value: '${_fmt(chashtStart)} – ${_fmt(zawal)}',
          ),
          _InfoTimeRow(
            icon: Icons.dinner_dining_outlined,
            iconColor: AppColors.success,
            title: 'Iftar begins',
            value: _fmt(maghrib),
          ),
        ],
      );
    });
  }
}

// ── Forbidden times (derived) ─────────────────────────────────

class _ForbiddenSection extends StatelessWidget {
  const _ForbiddenSection({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      controller.nowMs.value;
      if (!controller.autoEnabled.value) return const SizedBox.shrink();
      final map = {for (final e in controller.todayTimes) e.key: e.time};
      final sunrise = map[PrayerKey.sunrise];
      final dhuhr = map[PrayerKey.dhuhr];
      final sunset = map[PrayerKey.sunset];
      final maghrib = map[PrayerKey.maghrib];
      if (sunrise == null ||
          dhuhr == null ||
          sunset == null ||
          maghrib == null) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            'Forbidden times',
            trailing: Tooltip(
              message:
                  'Offering prayer is discouraged during these short windows.',
              triggerMode: TooltipTriggerMode.tap,
              child: Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: theme.colorScheme.error,
              ),
            ),
          ),
          _InfoTimeRow(
            icon: Icons.block_rounded,
            iconColor: AppColors.error,
            title: 'After sunrise',
            value:
                '${_fmt(sunrise)} – ${_fmt(sunrise.add(const Duration(minutes: 15)))}',
          ),
          _InfoTimeRow(
            icon: Icons.block_rounded,
            iconColor: AppColors.error,
            title: 'Midday (Zawal)',
            value:
                '${_fmt(dhuhr.subtract(const Duration(minutes: 6)))} – ${_fmt(dhuhr)}',
          ),
          _InfoTimeRow(
            icon: Icons.block_rounded,
            iconColor: AppColors.error,
            title: 'Before sunset',
            value: '${_fmt(sunset)} – ${_fmt(maghrib)}',
          ),
        ],
      );
    });
  }
}

class _InfoTimeRow extends StatelessWidget {
  const _InfoTimeRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.softElevation,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Custom reminders ──────────────────────────────────────────

class _CustomSection extends StatelessWidget {
  const _CustomSection({required this.controller});

  final PrayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      controller.nowMs.value;
      final list = controller.customPrayers;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('My reminders'),
          if (list.isEmpty)
            AppCard(
              child: Row(
                children: [
                  Icon(
                    Icons.alarm_add_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Add your own reminders: masjid jamaat time, Tahajjud, '
                      'Quran reading, Jumu\'ah and more.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final prayer in list)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _CustomTile(controller: controller, prayer: prayer),
              ),
        ],
      );
    });
  }
}

class _CustomTile extends StatelessWidget {
  const _CustomTile({required this.controller, required this.prayer});

  final PrayerController controller;
  final PrayerSchedule prayer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = controller.nextOccurrence(prayer);
    final clock = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(prayer.prayerTime);

    String nextText = 'No upcoming time';
    if (next != null) {
      final today = DateTime.now();
      final diff = DateTime(next.year, next.month, next.day)
          .difference(DateTime(today.year, today.month, today.day))
          .inDays;
      nextText = diff == 0
          ? 'Today'
          : (diff == 1 ? 'Tomorrow' : DateFormat('EEE, d MMM').format(next));
    }

    return Dismissible(
      key: ValueKey('reminder-${prayer.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          color: theme.colorScheme.errorContainer,
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      confirmDismiss: (_) async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete reminder?'),
            content: Text('"${prayer.name}" will stop alerting you.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        return ok == true;
      },
      onDismissed: (_) => controller.deleteCustom(prayer),
      child: AppCard(
        onTap: () => _ReminderEditor.open(context, existing: prayer),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
              child: Icon(
                Icons.alarm_rounded,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prayer.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$clock  •  ${_recurrenceLabel(prayer)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    prayer.isEnabled
                        ? '${controller.reminderLabel(prayer.reminderMinutesBefore)}  •  Next: $nextText'
                        : 'Off',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: prayer.isEnabled,
              onChanged: (v) => controller.toggleCustom(prayer, v),
            ),
          ],
        ),
      ),
    );
  }
}

String _recurrenceLabel(PrayerSchedule prayer) {
  switch (prayer.recurrence) {
    case PrayerRecurrence.once:
      final ms = prayer.onceDateMs;
      if (ms == null || ms <= 0) return 'Once';
      return DateFormat(
        'd MMM yyyy',
      ).format(DateTime.fromMillisecondsSinceEpoch(ms));
    case PrayerRecurrence.daily:
      return 'Every day';
    case PrayerRecurrence.weekly:
    case PrayerRecurrence.custom:
      final days = (prayer.repeatWeekdays.toList()..sort());
      if (days.length == 7) return 'Every day';
      return days.map(_weekdayShort).join(', ');
    case PrayerRecurrence.monthly:
      final ms = prayer.onceDateMs ?? prayer.createdAtMs;
      final day = DateTime.fromMillisecondsSinceEpoch(ms).day;
      return 'Monthly on day $day';
  }
}

String _weekdayShort(int weekday) =>
    const ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday];

// ── Prayer settings sheet ─────────────────────────────────────

class _PrayerSettingsSheet extends GetView<PrayerController> {
  const _PrayerSettingsSheet();

  static Future<void> open(BuildContext context) {
    return showAppSheet<void>(
      context,
      title: 'Prayer settings',
      builder: (_) => const _PrayerSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Calculated prayer times'),
            subtitle: const Text('Works offline, based on your location'),
            value: controller.autoEnabled.value,
            onChanged: controller.setAuto,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: controller.methodId.value,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Calculation method'),
            items: [
              for (final m in PrayerTimesService.methods)
                DropdownMenuItem(
                  value: m.id,
                  child: Text(m.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) {
              if (v != null) controller.setMethod(v);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Asr calculation', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: Text('Hanafi')),
              ButtonSegment(value: false, label: Text('Shafi\'i / others')),
            ],
            selected: {controller.hanafi.value},
            onSelectionChanged: (s) => controller.setHanafi(s.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<int>(
            initialValue: controller.leadMinutes.value,
            decoration: const InputDecoration(labelText: 'Remind me before'),
            items: [
              for (final m in PrayerTimesService.leadOptions)
                DropdownMenuItem(
                  value: m,
                  child: Text(m == 0 ? 'No early reminder' : '$m minutes'),
                ),
            ],
            onChanged: (v) {
              if (v != null) controller.setLead(v);
            },
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Alert at prayer time'),
            value: controller.notifyAtTime.value,
            onChanged: controller.setNotifyAtTime,
          ),
          const Divider(height: AppSpacing.xl),
          Text(
            'Adjust to your masjid',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            'Shift a time by a few minutes, for example to follow the jamaat.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final key in PrayerKey.values.where((k) => k != PrayerKey.sunset))
            _OffsetRow(controller: controller, prayerKey: key),
          const Divider(height: AppSpacing.xl),
          OutlinedButton.icon(
            onPressed: controller.sendTestNotification,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Send a test notification'),
          ),
          const SizedBox(height: 6),
          Obx(
            () => Text(
              '${controller.scheduledCount.value} alerts are scheduled.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _OffsetRow extends StatelessWidget {
  const _OffsetRow({required this.controller, required this.prayerKey});

  final PrayerController controller;
  final PrayerKey prayerKey;

  @override
  Widget build(BuildContext context) {
    final offset = controller.offsetFor(prayerKey);
    // Reading the observable list makes the row rebuild after a change.
    controller.todayTimes.length;
    return Row(
      children: [
        Expanded(child: Text(prayerKey.label())),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => controller.setOffset(prayerKey, offset - 1),
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(
          width: 64,
          child: Text(
            offset == 0 ? '0 min' : '${offset > 0 ? '+' : ''}$offset min',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => controller.setOffset(prayerKey, offset + 1),
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}

// ── Reminder editor ───────────────────────────────────────────

class _ReminderEditor extends StatefulWidget {
  const _ReminderEditor({this.existing});

  final PrayerSchedule? existing;

  static Future<void> open(BuildContext context, {PrayerSchedule? existing}) {
    return showAppSheet<void>(
      context,
      title: existing == null ? 'New reminder' : 'Edit reminder',
      builder: (_) => _ReminderEditor(existing: existing),
    );
  }

  @override
  State<_ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<_ReminderEditor> {
  static const _presets = [
    'Fajr jamaat',
    'Dhuhr jamaat',
    'Asr jamaat',
    'Maghrib jamaat',
    'Isha jamaat',
    'Jumu\'ah',
    'Tahajjud',
    'Duha',
    'Quran',
  ];

  final _name = TextEditingController();
  final _note = TextEditingController();
  late TimeOfDay _time;
  late int _lead;
  late bool _enabled;
  late PrayerRecurrence _recurrence;
  late DateTime _date;
  final Set<int> _days = {};
  bool _saving = false;

  PrayerController get _controller => Get.find<PrayerController>();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name.text = e?.name ?? '';
    _note.text = e?.note ?? '';
    _time = e?.prayerTime ?? const TimeOfDay(hour: 5, minute: 0);
    _lead = e?.reminderMinutesBefore ?? 10;
    _enabled = e?.isEnabled ?? true;
    _recurrence = e?.recurrence ?? PrayerRecurrence.daily;
    _date = e?.onceDateMs != null && e!.onceDateMs! > 0
        ? DateTime.fromMillisecondsSinceEpoch(e.onceDateMs!)
        : DateTime.now();
    _days.addAll(e?.repeatWeekdays ?? const []);
    if (_days.isEmpty && _recurrence != PrayerRecurrence.daily) {
      _days.add(DateTime.now().weekday);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      Get.snackbar('Check this', 'Give the reminder a name.');
      return;
    }
    if ((_recurrence == PrayerRecurrence.weekly ||
            _recurrence == PrayerRecurrence.custom) &&
        _days.isEmpty) {
      Get.snackbar('Check this', 'Pick at least one day.');
      return;
    }
    setState(() => _saving = true);
    await _controller.saveCustom(
      existing: widget.existing,
      name: _name.text,
      time: _time,
      reminderMinutesBefore: _lead,
      isEnabled: _enabled,
      recurrence: _recurrence,
      repeatWeekdays: _days.toList()..sort(),
      onceDateMs: DateTime(_date.year, _date.month, _date.day)
          .millisecondsSinceEpoch,
      note: _note.text,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final needsDate =
        _recurrence == PrayerRecurrence.once ||
        _recurrence == PrayerRecurrence.monthly;
    final needsDays =
        _recurrence == PrayerRecurrence.weekly ||
        _recurrence == PrayerRecurrence.custom;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 0,
          children: [
            for (final p in _presets)
              ActionChip(
                label: Text(p),
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _name.text = p),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: _time,
            );
            if (picked != null) setState(() => _time = picked);
          },
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Time',
              suffixIcon: Icon(Icons.access_time_rounded),
            ),
            child: Text(_time.format(context)),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<int>(
          initialValue: PrayerController.reminderOptions.contains(_lead)
              ? _lead
              : 10,
          decoration: const InputDecoration(labelText: 'Alert me'),
          items: [
            for (final m in PrayerController.reminderOptions)
              DropdownMenuItem(
                value: m,
                child: Text(_controller.reminderLabel(m)),
              ),
          ],
          onChanged: (v) => setState(() => _lead = v ?? _lead),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<PrayerRecurrence>(
          initialValue: _recurrence,
          decoration: const InputDecoration(labelText: 'Repeat'),
          items: const [
            DropdownMenuItem(
              value: PrayerRecurrence.daily,
              child: Text('Every day'),
            ),
            DropdownMenuItem(
              value: PrayerRecurrence.weekly,
              child: Text('Once a week'),
            ),
            DropdownMenuItem(
              value: PrayerRecurrence.custom,
              child: Text('Selected days'),
            ),
            DropdownMenuItem(
              value: PrayerRecurrence.monthly,
              child: Text('Every month'),
            ),
            DropdownMenuItem(
              value: PrayerRecurrence.once,
              child: Text('Only once'),
            ),
          ],
          onChanged: (v) {
            if (v == null) return;
            setState(() {
              _recurrence = v;
              if (v == PrayerRecurrence.weekly && _days.length != 1) {
                _days
                  ..clear()
                  ..add(DateTime.now().weekday);
              }
              if (v == PrayerRecurrence.custom && _days.isEmpty) {
                _days.add(DateTime.now().weekday);
              }
            });
          },
        ),
        if (needsDate) ...[
          const SizedBox(height: AppSpacing.md),
          DateField(
            label: _recurrence == PrayerRecurrence.monthly
                ? 'Day of month (from this date)'
                : 'Date',
            value: _date,
            firstDate: DateTime.now().subtract(const Duration(days: 1)),
            lastDate: DateTime.now().add(const Duration(days: 3650)),
            onChanged: (d) => setState(() => _date = d),
          ),
        ],
        if (needsDays) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 6,
            children: [
              for (var d = DateTime.monday; d <= DateTime.sunday; d++)
                FilterChip(
                  label: Text(_weekdayShort(d)),
                  selected: _days.contains(d),
                  onSelected: (v) => setState(() {
                    if (_recurrence == PrayerRecurrence.weekly) {
                      _days
                        ..clear()
                        ..add(d);
                    } else if (v) {
                      _days.add(d);
                    } else {
                      _days.remove(d);
                    }
                  }),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _note,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Reminder on'),
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save reminder'),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Alerts are checked and re-planned every time you open DayLee.',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
