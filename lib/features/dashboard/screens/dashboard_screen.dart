
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../common/widgets/app_card.dart';
import '../../../common/widgets/app_global_header.dart';
import '../../../common/widgets/app_sheet.dart';
import '../../../common/widgets/elastic_refresh.dart';
import '../../../common/widgets/scenery_backdrop.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/nav/nav_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_appearance.dart';
import '../../../core/utils/currency_helper.dart';
import '../../../data/services/category_service.dart';
import '../../../data/services/prayer_times_service.dart';
import '../../money_management/models/money_transaction.dart';
import '../../prayer_reminder/widgets/mosque_scene.dart';
import '../../shell/shell_controller.dart';
import '../../weather/weather_screen.dart' show enableWeatherFlow;
import '../../weather/weather_visuals.dart';
import '../../tasks/controllers/tasks_controller.dart';
import '../../tasks/models/task_item.dart';
import '../controllers/dashboard_controller.dart';

class DashboardScreen extends GetView<DashboardController> {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppGlobalHeader(),
      body: SafeArea(
        bottom: false,
        child: ElasticRefresh(
          onRefresh: () => controller.refreshAll(forceWeather: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
            ),
            children: [
              _Reveal(0, child: _Greeting(controller: controller)),
              const SizedBox(height: AppSpacing.lg),
              _Reveal(1, child: _BalanceHero(controller: controller)),
              const SizedBox(height: AppSpacing.md),
              _Reveal(2, child: _StatTiles(controller: controller)),
              const SizedBox(height: AppSpacing.md),
              _Reveal(3, child: _WeatherCard(controller: controller)),
              Obx(
                () => controller.prayerOn.value
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: _Reveal(4, child: _PrayerCard(controller: controller)),
                      )
                    : const SizedBox.shrink(),
              ),
              ValueListenableBuilder<int>(
                valueListenable: NavConfig.changes,
                builder: (_, _, _) =>
                    NavConfig.has(AppTab.tasks) && Get.isRegistered<TasksController>()
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: _Reveal(5, child: const _TasksCard()),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.lg),
              _Reveal(5, child: const _QuickActions()),
              const SizedBox(height: AppSpacing.lg),
              _Reveal(6, child: _RecentActivity(controller: controller)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and slides a section in once, staggered by [index].
class _Reveal extends StatelessWidget {
  const _Reveal(this.index, {required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 24), child: child),
      ),
      child: child,
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            controller.greeting.value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            controller.todayDateLabel.value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Balance ───────────────────────────────────────────────────

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final c = controller.summary.value;
      if (c == null) return const SizedBox(height: 160);
      final delta = controller.trendDelta.value;
      final up = delta > 0;

      return GestureDetector(
        onTap: () => ShellController.open(AppTab.finance, financePage: 0),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: context.heroGradient,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            boxShadow: [
              BoxShadow(
                color: AppColors.deepGreen.withValues(alpha: 0.30),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Stack(
              children: [
                // Warm sunrise glow (top-right), on-brand with the sun-clock.
                Positioned(
                  right: -38,
                  top: -46,
                  child: Container(
                    width: 196,
                    height: 196,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Color(0x6BF3C978),
                          Color(0x00F3C978),
                        ],
                      ),
                    ),
                  ),
                ),
                // A small golden sun peeking from the corner.
                Positioned(
                  right: 22,
                  top: 14,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0xFFF7D98A), Color(0xFFE6A733)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE6A733).withValues(alpha: 0.5),
                          blurRadius: 22,
                        ),
                      ],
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
                  Expanded(
                    child: Text(
                      'Left to spend this cycle',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyHelper.format(c.closingTotal),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _HeroBox(
                    icon: Icons.payments_rounded,
                    label: 'Cash',
                    value: c.closingCash,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _HeroBox(
                    icon: Icons.account_balance_rounded,
                    label: 'Online',
                    value: c.closingOnline,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _HeroBox(
                    icon: Icons.savings_rounded,
                    label: 'Savings',
                    value: controller.totalSavings.value,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: LinearProgressIndicator(
                  value: c.spentRatio,
                  minHeight: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  valueColor: AlwaysStoppedAnimation(
                    c.spentRatio > 0.9 ? const Color(0xFFFFD166) : Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${(c.spentRatio * 100).round()}% used  •  ${c.daysLeft()} days left',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                  if (controller.hasTrend.value)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          up
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          size: 16,
                          color: up ? const Color(0xFFFFD166) : Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${up ? '+' : '−'}${CurrencyHelper.formatShort(delta.abs())} vs last cycle',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      );
    });
  }
}

class _HeroBox extends StatelessWidget {
  const _HeroBox({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyHelper.formatShort(value),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTiles extends StatelessWidget {
  const _StatTiles({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final c = controller.summary.value;
      if (c == null) return const SizedBox.shrink();
      return Row(
        children: [
          Expanded(
            child: _StatTile(
              icon: Icons.today_rounded,
              variant: 0,
              withSun: true,
              label: 'Spent today',
              value: CurrencyHelper.formatShort(controller.spentToday.value),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatTile(
              icon: Icons.show_chart_rounded,
              variant: 2,
              label: 'Daily average',
              value: CurrencyHelper.formatRounded(c.dailyAverage()),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _StatTile(
              icon: Icons.shield_moon_rounded,
              variant: 1,
              label: 'Safe per day',
              value: CurrencyHelper.formatRounded(c.safePerDay()),
            ),
          ),
        ],
      );
    });
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.variant,
    required this.label,
    required this.value,
    this.withSun = false,
  });

  final IconData icon;
  final int variant;
  final String label;
  final String value;
  final bool withSun;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const radius = BorderRadius.all(Radius.circular(AppRadius.lg));
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: radius,
        border: Border.all(color: AppColors.lightBorder),
        boxShadow: AppColors.softElevation,
      ),
      child: SceneryBackdrop(
        variant: variant,
        tint: AppColors.sage,
        sun: withSun ? AppColors.accentPink : null,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: AppColors.ink),
              ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Weather ───────────────────────────────────────────────────

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      final status = controller.weatherStatus.value;
      final w = controller.weather.value;

      if (status == WeatherStatus.off) {
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF3EEE0), Color(0xFFEBE3D1)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.lightBorder),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wb_sunny_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'See the weather here',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Turn on location for the forecast and exact prayer times.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                onPressed: () => enableWeatherFlow(context, controller),
                child: const Text('Allow'),
              ),
            ],
          ),
        );
      }

      if (w == null) {
        return AppCard(
          child: SizedBox(
            height: 64,
            child: Center(
              child: status == WeatherStatus.loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off_rounded, size: 20),
                        const SizedBox(width: 8),
                        const Text('Weather unavailable right now'),
                        TextButton(
                          onPressed: () => controller.loadWeather(force: true),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
            ),
          ),
        );
      }

      return GestureDetector(
        onTap: () => ShellController.open(AppTab.weather),
        child: SizedBox(
          height: 196,
          child: WeatherBackdrop(
            kind: w.kind,
            isDay: w.isDay,
            borderRadius: BorderRadius.circular(30),
            intensity: 0.8,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.near_me_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          w.place.isEmpty ? 'Your location' : w.place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${w.temperature.round()}°',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 66,
                          height: 0.95,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    weatherIconFor(w.kind, w.isDay),
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      w.description,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                'H ${w.tempMax.round()}°  L ${w.tempMin.round()}°  •  Feels ${w.feelsLike.round()}°',
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _WeatherChip(icon: Icons.umbrella_rounded, text: '${w.precipitationChance}%'),
                      const SizedBox(width: 8),
                      _WeatherChip(icon: Icons.opacity_rounded, text: '${w.humidity}%'),
                      const SizedBox(width: 8),
                      _WeatherChip(icon: Icons.air_rounded, text: '${w.windKmh.round()} km/h'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _WeatherChip extends StatelessWidget {
  const _WeatherChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Prayer ────────────────────────────────────────────────────

String _hms(Duration d) {
  final total = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(h)}:${two(m)}:${two(s)}';
}

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeFmt = DateFormat.jm();

    return Obx(() {
      controller.nowMs.value; // rebuild every second
      final status = controller.prayerStatus.value;
      if (status == null) return const SizedBox.shrink();
      final current = status.current;
      final next = status.next;
      final prayers = controller.todayPrayers;
      final all = controller.todayAll;
      final sunrise = all.firstWhereOrNull((e) => e.key == PrayerKey.sunrise);
      final sunset = all.firstWhereOrNull((e) => e.key == PrayerKey.sunset);

      final title = current != null ? current.name : 'Next: ${next?.name ?? ''}';
      final subtitle = current != null
          ? 'Time left until ${status.windowLabel}'
          : 'Starts in';
      final countdown = current != null
          ? _hms(status.remaining)
          : _hms(next == null ? Duration.zero : next.time.difference(status.now));

      final heroKey = current?.key ?? next?.key ?? PrayerKey.fajr;

      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF123047).withValues(alpha: 0.38),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            children: [
              Positioned.fill(
                child: PrayerSkyBackdrop(
                  prayer: heroKey,
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              // Scrim so the white content stays readable on every phase.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.black.withValues(alpha: 0.46),
                        Colors.black.withValues(alpha: 0.24),
                      ],
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => ShellController.open(AppTab.prayer),
                  child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.mosque_rounded, color: AppColors.prayerGlow, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          current != null ? 'Current prayer' : 'Prayer times',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        countdown,
                        style: const TextStyle(
                          color: AppColors.prayerMoon,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: LinearProgressIndicator(
                      value: status.progress,
                      minHeight: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: const AlwaysStoppedAnimation(AppColors.prayerAccent),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        current != null ? timeFmt.format(current.time) : 'Now',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                      Text(
                        '${status.windowLabel} ${timeFmt.format(status.windowEnd)}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final p in prayers)
                        Expanded(
                          child: _PrayerDot(
                            name: p.name,
                            time: timeFmt.format(p.time).replaceAll(' ', ''),
                            isCurrent: current != null &&
                                current.key == p.key &&
                                current.time.day == p.time.day,
                            passed: !p.time.isAfter(status.now),
                          ),
                        ),
                    ],
                  ),
                  if (sunrise != null && sunset != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _SunPill(
                            icon: Icons.wb_twilight_rounded,
                            label: 'Sunrise',
                            time: timeFmt.format(sunrise.time),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SunPill(
                            icon: Icons.nights_stay_rounded,
                            label: 'Sunset',
                            time: timeFmt.format(sunset.time),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
                  ),
                ),
              ],
            ),
          ),
      );
    });
  }
}

class _SunPill extends StatelessWidget {
  const _SunPill({required this.icon, required this.label, required this.time});

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.prayerGlow),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const Spacer(),
          Text(
            time,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerDot extends StatelessWidget {
  const _PrayerDot({
    required this.name,
    required this.time,
    required this.isCurrent,
    required this.passed,
  });

  final String name;
  final String time;
  final bool isCurrent;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final dim = passed && !isCurrent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isCurrent ? AppColors.prayerAccent : Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: AppColors.prayerAccent.withValues(alpha: 0.5),
                  blurRadius: 14,
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                color: isCurrent
                    ? const Color(0xFF062A36)
                    : Colors.white.withValues(alpha: dim ? 0.45 : 0.8),
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isCurrent
                    ? const Color(0xFF062A36)
                    : Colors.white.withValues(alpha: dim ? 0.45 : 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Quick actions & activity ──────────────────────────────────

class _TasksCard extends StatelessWidget {
  const _TasksCard();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<TasksController>();
    final theme = Theme.of(context);
    return Obx(() {
      final list = c.homeList;
      final shown = list.take(3).toList();
      return AppCard(
        onTap: () => ShellController.open(AppTab.tasks),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.task_alt_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tasks today',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${c.todayDone}/${c.todayTotal} done',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (shown.isEmpty)
              Text(
                c.todayTotal == 0 ? 'Nothing planned. Tap to add a task.' : 'All done. Nice work!',
                style: theme.textTheme.bodySmall,
              )
            else
              for (final t in shown)
                InkWell(
                  onTap: () => c.toggle(t),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.radio_button_unchecked_rounded, size: 22, color: t.priority.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        if (t.isOverdue)
                          Text('Overdue', style: theme.textTheme.labelSmall?.copyWith(color: AppColors.error)),
                      ],
                    ),
                  ),
                ),
            if (list.length > shown.length)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('+${list.length - shown.length} more', style: theme.textTheme.bodySmall),
              ),
          ],
        ),
      );
    });
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String label, VoidCallback onTap, {Color? dot}) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.055),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ink.withValues(alpha: 0.07)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(icon, color: AppColors.ink),
                      // A tiny coloured dot carries meaning (in / out) without
                      // flooding the card with colour.
                      if (dot != null)
                        Positioned(
                          top: 13,
                          right: 15,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Quick actions'),
        Row(
          children: [
            action(
              Icons.remove_circle_outline_rounded,
              'Expense',
              () => Get.toNamed(
                AppRoutes.addTransaction,
                arguments: {'type': 'expense'},
              ),
              dot: AppColors.error,
            ),
            action(
              Icons.add_circle_outline_rounded,
              'Income',
              () => Get.toNamed(
                AppRoutes.addTransaction,
                arguments: {'type': 'income'},
              ),
              dot: AppColors.success,
            ),
            action(
              Icons.swap_horiz_rounded,
              'Move money',
              () => ShellController.open(AppTab.finance, financePage: 2),
            ),
            action(
              Icons.savings_rounded,
              'Savings',
              () => ShellController.open(AppTab.finance, financePage: 3),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final items = controller.recent;
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              'Recent activity',
              trailing: TextButton(
                onPressed: () => ShellController.open(AppTab.finance, financePage: 0),
                child: const Text('See all'),
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Center(
                  child: Text(
                    'Nothing yet. Add your first expense with the button above.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              )
            else
              for (final tx in items) _RecentTile(controller: controller, tx: tx),
          ],
        ),
      );
    });
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.controller, required this.tx});

  final DashboardController controller;
  final MoneyTransaction tx;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = tx.type == MoneyTransactionType.income;
    final date = DateTime.fromMillisecondsSinceEpoch(tx.dateMs);
    final now = DateTime.now();
    final diff = DateTime(now.year, now.month, now.day)
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    final when = diff == 0
        ? 'Today'
        : (diff == 1 ? 'Yesterday' : DateFormat('d MMM').format(date));

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => Get.toNamed(
        AppRoutes.addTransaction,
        arguments: {'transactionId': tx.id},
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor:
                  CategoryService.color(tx.category).withValues(alpha: 0.14),
              child: Icon(
                CategoryService.icon(tx.category),
                size: 20,
                color: CategoryService.color(tx.category),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    CategoryService.label(tx.category),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$when  •  ${controller.walletName(tx.sourceWalletId)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${isIncome ? '+' : '−'}${CurrencyHelper.formatShort(tx.amount)}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: isIncome ? AppColors.success : AppColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

