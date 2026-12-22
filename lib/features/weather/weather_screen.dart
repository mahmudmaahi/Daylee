import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import '../../common/widgets/elastic_refresh.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/utils/moon_phase.dart';
import '../../core/constants/app_spacing.dart';
import '../../data/services/location_service.dart';
import '../../data/services/weather_service.dart';
import '../dashboard/controllers/dashboard_controller.dart';
import 'weather_visuals.dart';

/// Full forecast page in the style of the phone's own weather app: an
/// animated sky for the current conditions, hourly strip, 7-day outlook and
/// detail tiles.
class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : Get.put(DashboardController());

    return Obx(() {
      final w = c.weather.value;
      final status = c.weatherStatus.value;
      final isDark = Theme.of(context).brightness == Brightness.dark;

      if (status == WeatherStatus.off) {
        return _Off(controller: c);
      }
      if (w == null) {
        return Scaffold(
          body: Center(
            child: status == WeatherStatus.loading
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_rounded, size: 48),
                      const SizedBox(height: 12),
                      const Text('Weather is not available right now.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => c.loadWeather(force: true),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
          ),
        );
      }

      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: Navigator.of(context).canPop()
            ? AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                foregroundColor: Colors.white,
              )
            : null,
        body: WeatherBackdrop(
          kind: w.kind,
          isDay: w.isDay,
          child: SafeArea(
            bottom: false,
            child: ElasticRefresh(
              color: Colors.white,
              onRefresh: () => c.loadWeather(force: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  MediaQuery.of(context).padding.bottom + AppSpacing.lg,
                ),
                children: [
                  _Top(w: w),
                  const SizedBox(height: AppSpacing.xl),
                  if (w.hourly.isNotEmpty) _Hourly(w: w, dark: isDark),
                  const SizedBox(height: AppSpacing.md),
                  if (w.daily.isNotEmpty) _Daily(w: w),
                  const SizedBox(height: AppSpacing.md),
                  if (w.sunrise != null && w.sunset != null) _SunArc(w: w),
                  const SizedBox(height: AppSpacing.md),
                  _Details(w: w),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Text(
                      'Updated ${DateFormat.jm().format(w.fetchedAt)}  •  Open-Meteo',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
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

class _Off extends StatelessWidget {
  const _Off({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WeatherBackdrop(
        kind: WeatherKind.partlyCloudy,
        isDay: true,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_rounded, size: 64, color: Colors.white),
                  const SizedBox(height: 16),
                  Text(
                    'See the weather where you are',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Allow location for a live forecast. It also keeps prayer times exact wherever you go. Your location stays on this phone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1E88E5),
                    ),
                    onPressed: () => enableWeatherFlow(context, controller),
                    child: const Text('Allow location'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for location and explains what to do when it is refused. Shared by
/// the Home card and this page.
Future<void> enableWeatherFlow(BuildContext context, DashboardController c) async {
  final access = await c.enableWeather();
  switch (access) {
    case LocationAccess.granted || LocationAccess.off:
      return;
    case LocationAccess.serviceDisabled:
      Get.snackbar('Location is off', 'Turn on location services and try again.');
    case LocationAccess.denied:
      Get.snackbar('Permission needed', 'Allow location access to see the weather.');
    case LocationAccess.deniedForever:
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Location is blocked'),
          content: const Text(
            'Open app settings and allow Location for DayLee to see the weather.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(d).pop(),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(d).pop();
                LocationService.openSettings();
              },
              style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
              child: const Text('Open settings'),
            ),
          ],
        ),
      );
  }
}

class _Top extends StatelessWidget {
  const _Top({required this.w});

  final WeatherSnapshot w;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.near_me_rounded, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                w.place.isEmpty ? 'Your location' : w.place,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const _RefreshLocation(),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${w.temperature.round()}°',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 104,
            height: 1,
            fontWeight: FontWeight.w200,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(weatherIconFor(w.kind, w.isDay), color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(
              w.description,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'H ${w.tempMax.round()}°   L ${w.tempMin.round()}°   •   Feels like ${w.feelsLike.round()}°',
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        if (w.precipitationChance >= 30)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Glass(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.umbrella_rounded, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    '${w.precipitationChance}% chance of rain today - take an umbrella',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Frosted glass panel used on the weather backdrop.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 26,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Hourly extends StatelessWidget {
  const _Hourly({required this.w, required this.dark});

  final WeatherSnapshot w;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final hours = w.hourly;
    final fmt = DateFormat('h a');
    return _Glass(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12, bottom: 10),
            child: _CardTitle(icon: Icons.schedule_rounded, text: 'HOURLY FORECAST'),
          ),
          SizedBox(
            height: 112,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              itemCount: hours.length,
              itemBuilder: (_, i) {
                final h = hours[i];
                final kind = weatherKindOf(h.weatherCode);
                return Container(
                  width: 62,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: i == 0
                      ? BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                        )
                      : null,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        i == 0 ? 'Now' : fmt.format(h.time),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      Icon(weatherIconFor(kind, h.isDay), color: Colors.white, size: 24),
                      Text(
                        h.rainChance >= 20 ? '${h.rainChance}%' : ' ',
                        style: const TextStyle(color: Color(0xFFB9E3FF), fontSize: 11),
                      ),
                      Text(
                        '${h.temperature.round()}°',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Daily extends StatelessWidget {
  const _Daily({required this.w});

  final WeatherSnapshot w;

  @override
  Widget build(BuildContext context) {
    final days = w.daily;
    final low = days.map((d) => d.tempMin).reduce(math.min);
    final high = days.map((d) => d.tempMax).reduce(math.max);
    final span = math.max(1.0, high - low);

    return _Glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle(icon: Icons.calendar_month_rounded, text: '7-DAY FORECAST'),
          const SizedBox(height: 6),
          for (var i = 0; i < days.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  SizedBox(
                    width: 52,
                    child: Text(
                      i == 0 ? 'Today' : DateFormat('EEE').format(days[i].date),
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ),
                  SizedBox(
                    width: 52,
                    child: Row(
                      children: [
                        Icon(
                          weatherIconFor(weatherKindOf(days[i].weatherCode), true),
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          days[i].rainChance >= 20 ? '${days[i].rainChance}%' : '',
                          style: const TextStyle(color: Color(0xFFB9E3FF), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${days[i].tempMin.round()}°',
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final left = (days[i].tempMin - low) / span;
                        final width = (days[i].tempMax - days[i].tempMin) / span;
                        return Stack(
                          children: [
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            Positioned(
                              left: box.maxWidth * left,
                              width: math.max(8, box.maxWidth * width),
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF8EE4FF), Color(0xFFFFD36B)],
                                  ),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${days[i].tempMax.round()}°',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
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

class _SunArc extends StatelessWidget {
  const _SunArc({required this.w});

  final WeatherSnapshot w;

  @override
  Widget build(BuildContext context) {
    final rise = w.sunrise!;
    final set = w.sunset!;
    final now = DateTime.now();
    final total = set.difference(rise).inSeconds;
    final progress = total <= 0
        ? 0.0
        : (now.difference(rise).inSeconds / total).clamp(0.0, 1.0).toDouble();
    final fmt = DateFormat.jm();

    return _Glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle(icon: Icons.wb_twilight_rounded, text: 'SUNRISE & SUNSET'),
          const SizedBox(height: 8),
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(painter: _ArcPainter(progress)),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SunLabel(label: 'Sunrise', time: fmt.format(rise)),
              _SunLabel(label: 'Sunset', time: fmt.format(set), end: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _SunLabel extends StatelessWidget {
  const _SunLabel({required this.label, required this.time, this.end = false});

  final String label;
  final String time;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(
          time,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(10, 8, size.width - 20, (size.height - 8) * 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white.withValues(alpha: 0.3);
    canvas.drawArc(rect, math.pi, math.pi, false, track);

    final done = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFD36B);
    canvas.drawArc(rect, math.pi, math.pi * progress, false, done);

    final angle = math.pi + math.pi * progress;
    final center = rect.center;
    final p = Offset(
      center.dx + math.cos(angle) * rect.width / 2,
      center.dy + math.sin(angle) * rect.height / 2,
    );
    canvas.drawCircle(
      p,
      12,
      Paint()
        ..color = const Color(0xFFFFE27A).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(p, 7, Paint()..color = const Color(0xFFFFE27A));

    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) => old.progress != progress;
}

/// Small button next to the place name: re-reads the phone's location, then
/// reloads weather and prayer times for it.
class _RefreshLocation extends StatefulWidget {
  const _RefreshLocation();

  @override
  State<_RefreshLocation> createState() => _RefreshLocationState();
}

class _RefreshLocationState extends State<_RefreshLocation> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final c = Get.find<DashboardController>();
      await c.refreshAll(forceWeather: true);
      final place = c.weather.value?.place ?? '';
      Get.snackbar(
        'Location updated',
        place.isEmpty ? 'Weather and prayer times refreshed.' : '$place: weather and prayer times refreshed.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: _busy
          ? const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : IconButton(
              tooltip: 'Update my location',
              padding: EdgeInsets.zero,
              onPressed: _run,
              icon: const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
            ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.w});

  final WeatherSnapshot w;

  @override
  Widget build(BuildContext context) {
    String uvLabel(double uv) {
      if (uv < 3) return 'Low';
      if (uv < 6) return 'Moderate';
      if (uv < 8) return 'High';
      if (uv < 11) return 'Very high';
      return 'Extreme';
    }

    final moon = MoonPhase.at(DateTime.now());
    final tiles = <(IconData, String, String, String)>[
      (Icons.thermostat_rounded, 'FEELS LIKE', '${w.feelsLike.round()}°',
          w.feelsLike > w.temperature + 1
              ? 'Feels warmer than the air'
              : (w.feelsLike < w.temperature - 1 ? 'Feels cooler' : 'Close to the real temperature')),
      (Icons.opacity_rounded, 'HUMIDITY', '${w.humidity}%',
          w.humidity >= 75 ? 'Sticky and humid' : (w.humidity <= 35 ? 'Dry air' : 'Comfortable')),
      (Icons.air_rounded, 'WIND', '${w.windKmh.round()} km/h', 'From the ${w.windCompass}'),
      (Icons.umbrella_rounded, 'RAIN CHANCE', '${w.precipitationChance}%', 'Highest today'),
      if (w.uvIndex > 0)
        (Icons.wb_sunny_rounded, 'UV INDEX', w.uvIndex.round().toString(), uvLabel(w.uvIndex)),
      if (w.pressure > 0)
        (Icons.speed_rounded, 'PRESSURE', '${w.pressure.round()} hPa', 'Sea level'),
      if (w.visibilityKm > 0)
        (Icons.visibility_rounded, 'VISIBILITY', '${w.visibilityKm.toStringAsFixed(w.visibilityKm >= 10 ? 0 : 1)} km',
            w.visibilityKm >= 10 ? 'Clear view' : 'Reduced'),
      (Icons.cloud_rounded, 'CLOUD COVER', '${w.cloudCover}%', 'Of the sky'),
      (Icons.nightlight_round, 'MOON', '${(moon.illumination * 100).round()}%', moon.name),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final t in tiles)
              SizedBox(
                width: width,
                child: _Glass(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CardTitle(icon: t.$1, text: t.$2),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          t.$3,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t.$4,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white70),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
