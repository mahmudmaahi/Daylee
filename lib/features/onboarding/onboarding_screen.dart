import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../common/widgets/app_logo.dart';
import '../../common/widgets/daylee_sun_clock.dart';
import '../../core/bootstrap.dart';
import '../../core/nav/nav_config.dart';
import '../../core/router/app_router.dart';
import '../../core/security/app_lock_policy.dart';
import '../../data/services/location_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/storage_service.dart';
import '../weather/weather_visuals.dart';
import '../../data/services/weather_service.dart';

/// The first-run tour: short, animated pages that show what each part of the
/// app does, ending with a choice of which sections to use.
///
/// Also reachable from Settings ("Replay the welcome tour"), in which case it
/// closes back to Settings instead of opening Home.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final _page = PageController();
  int _index = 0;

  // Last page choices.
  late bool _prayer = NavConfig.prayerEnabled && NavConfig.has(AppTab.prayer);
  late bool _wishlist = NavConfig.has(AppTab.wishlist);
  late bool _memories = NavConfig.has(AppTab.memories);
  late bool _weather = NavConfig.has(AppTab.weather);
  bool _location = true;
  bool _finishing = false;

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  static const int _pages = 7;

  @override
  void initState() {
    super.initState();
    // First run: Prayers on by default (this is a personal app), everything
    // can be switched off on the last page.
    if (!widget.replay) {
      _prayer = true;
      _wishlist = true;
      _memories = false;
      _weather = false;
    }
  }

  @override
  void dispose() {
    _page.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_index >= _pages - 1) {
      _finish();
    } else {
      _page.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);

    final tabs = <AppTab>[
      AppTab.home,
      AppTab.finance,
      AppTab.tasks,
      if (_prayer) AppTab.prayer,
      if (_wishlist) AppTab.wishlist,
      if (_memories) AppTab.memories,
      if (_weather) AppTab.weather,
      AppTab.settings,
    ];
    await NavConfig.save(tabs);
    await NavConfig.setPrayerEnabled(_prayer);
    await StorageService.setBool('onboarding_done_v1', true);

    if (!widget.replay) {
      if (_location) {
        final access = await LocationService.enable();
        if (access == LocationAccess.granted) {
          unawaited(LocationService.refresh().then((_) => WeatherService.load(force: true)));
        }
      }
      await NotificationService.requestPermission();
      await StorageService.setBool('notif_permission_asked', true);
      unawaited(AppBootstrap.resync(force: true));
    }

    if (!mounted) return;
    if (widget.replay) {
      Navigator.of(context).pop();
    } else {
      final locked = StorageService.getBool(AppLockPolicy.enabledKey);
      Get.offAllNamed(locked ? AppRoutes.lock : AppRoutes.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    final pages = <_PageData>[
      _PageData(
        title: 'Welcome to DayLee',
        body:
            'One calm place for your money, your prayers, the weather and the things you are saving for.',
        art: _WelcomeArt(t: _loop),
      ),
      _PageData(
        title: 'Know what you can spend',
        body:
            'Keep cash and online wallets, log expenses in two taps, and see how much is safe to spend each day until your allowance renews.',
        art: _MoneyArt(t: _loop),
      ),
      _PageData(
        title: 'Never miss a prayer',
        body:
            'Exact times for where you are, a live countdown to the end of the current prayer, sunrise and sunset, and reminders that tidy themselves away.',
        art: _PrayerArt(t: _loop),
      ),
      _PageData(
        title: 'Weather you can feel',
        body:
            'A live forecast with an animated sky, hourly and 7-day outlook, rain alerts and the sun’s path across the day.',
        art: _WeatherArt(t: _loop),
      ),
      _PageData(
        title: 'Wish. Rank. Save.',
        body:
            'Add things you want with photos, videos or a product link. Drag to set priorities and set money aside until you can buy them.',
        art: _WishArt(t: _loop),
      ),
      _PageData(
        title: 'Keep your moments',
        body:
            'A private scrapbook for the days worth remembering — photos and video, the place, a few words, a rating or a voice note. Revisit them by feed, calendar or “On this day”.',
        art: _MemoriesArt(t: _loop),
      ),
      _PageData(
        title: 'Make it yours',
        body: 'Choose what shows in your bottom bar. You can change this any time in Settings.',
        art: _ChoiceArt(
          prayer: _prayer,
          wishlist: _wishlist,
          memories: _memories,
          weather: _weather,
        ),
        extra: _Choices(
          prayer: _prayer,
          wishlist: _wishlist,
          memories: _memories,
          weather: _weather,
          location: _location,
          showLocation: !widget.replay,
          onPrayer: (v) => setState(() => _prayer = v),
          onWishlist: (v) => setState(() => _wishlist = v),
          onMemories: (v) => setState(() => _memories = v),
          onWeather: (v) => setState(() => _weather = v),
          onLocation: (v) => setState(() => _location = v),
        ),
      ),
    ];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF0F2A20), Color(0xFF0B0F1A)]
                : const [Color(0xFFEDE9FF), Color(0xFFF7F8FD)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                child: Row(
                  children: [
                    const AppLogo(size: 28),
                    const Spacer(),
                    if (_index < _pages - 1)
                      TextButton(
                        onPressed: () => _page.animateToPage(
                          _pages - 1,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                        ),
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _page,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final d = pages[i];
                    return AnimatedBuilder(
                      animation: _page,
                      builder: (context, _) {
                        final pos = _page.hasClients && _page.position.haveDimensions
                            ? (_page.page ?? _index.toDouble())
                            : _index.toDouble();
                        final delta = (pos - i).clamp(-1.0, 1.0);
                        return Opacity(
                          opacity: (1 - delta.abs() * 0.8).clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(-delta * 60, 0),
                            child: _OnboardPage(data: d, active: i == _index),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Row(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < _pages; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(right: 6),
                            height: 8,
                            width: i == _index ? 26 : 8,
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? primary
                                  : primary.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _finishing ? null : _next,
                      style: FilledButton.styleFrom(
                        minimumSize: Size(_index == _pages - 1 ? 160 : 120, 54),
                      ),
                      child: _finishing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.4),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_index == _pages - 1 ? 'Get started' : 'Next'),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_rounded, size: 20),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageData {
  const _PageData({
    required this.title,
    required this.body,
    required this.art,
    this.extra,
  });

  final String title;
  final String body;
  final Widget art;
  final Widget? extra;
}

class _OnboardPage extends StatefulWidget {
  const _OnboardPage({required this.data, required this.active});

  final _PageData data;
  final bool active;

  @override
  State<_OnboardPage> createState() => _OnboardPageState();
}

class _OnboardPageState extends State<_OnboardPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _in.forward();
  }

  @override
  void didUpdateWidget(covariant _OnboardPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _in.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Animation<double> step(double a, double b) => CurvedAnimation(
      parent: _in,
      curve: Interval(a, b, curve: Curves.easeOutCubic),
    );

    Widget reveal(Widget child, Animation<double> a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(a),
        child: child,
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: Tween(begin: 0.85, end: 1.0).animate(step(0, 0.6)),
                  child: FadeTransition(
                    opacity: step(0, 0.5),
                    child: SizedBox(
                      height: math.min(300, box.maxHeight * 0.46),
                      width: double.infinity,
                      child: widget.data.art,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                reveal(
                  Text(
                    widget.data.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  step(0.2, 0.7),
                ),
                const SizedBox(height: 12),
                reveal(
                  Text(
                    widget.data.body,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  step(0.35, 0.9),
                ),
                if (widget.data.extra != null) ...[
                  const SizedBox(height: 20),
                  reveal(widget.data.extra!, step(0.5, 1)),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Illustrations ─────────────────────────────────────────────

/// Welcome page: the DayLee mark itself, playing its own sunrise intro (the
/// sun rises over the hills, the hands sweep and settle) inside a soft,
/// breathing halo. No orbiting icons — the brand mark is the hero.
class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    const gold = Color(0xFFE6A733);
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) {
        final raw = t.value;
        // Play the mark's sunrise intro over the first ~62% of the loop, then
        // hold the finished mark; the halo keeps gently breathing throughout.
        final progress = Curves.easeOutCubic.transform(
          (raw / 0.62).clamp(0.0, 1.0),
        );
        final breathe = math.sin(raw * 2 * math.pi) * 0.5 + 0.5;
        const markSize = 156.0;
        return Center(
          child: SizedBox(
            width: 240,
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft breathing halo.
                Container(
                  width: 196 + breathe * 18,
                  height: 196 + breathe * 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        gold.withValues(alpha: 0.16 + breathe * 0.06),
                        primary.withValues(alpha: 0.06),
                        primary.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
                // A faint orbit ring, drawn once (not spinning icons).
                Container(
                  width: 206,
                  height: 206,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primary.withValues(alpha: 0.12),
                      width: 1.5,
                    ),
                  ),
                ),
                // The mark, playing its sunrise intro.
                Container(
                  width: markSize,
                  height: markSize,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(markSize * 0.24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0B3627).withValues(alpha: 0.38),
                        blurRadius: 36,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: DayleeSunClock(size: markSize, progress: progress),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MoneyArt extends StatelessWidget {
  const _MoneyArt({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) {
        final v = t.value * 2 * math.pi;
        Widget card(String label, String amount, IconData icon, Color a, Color b, double phase, double rot) {
          return Transform.translate(
            offset: Offset(0, math.sin(v + phase) * 7),
            child: Transform.rotate(
              angle: rot,
              child: Container(
                width: 190,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [a, b]),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: a.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(icon, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          Text(
                            amount,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // A coin that keeps dropping into the stack.
        final drop = (t.value * 3) % 1.0;
        return Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                card('Savings', '৳ 4,000', Icons.savings_rounded,
                    const Color(0xFF34D399), const Color(0xFFA3E635), 0.0, -0.04),
                const SizedBox(height: 10),
                card('Online', '৳ 2,350', Icons.account_balance_rounded,
                    const Color(0xFF2563EB), const Color(0xFF38BDF8), 1.2, 0.03),
                const SizedBox(height: 10),
                card('Cash', '৳ 1,180', Icons.payments_rounded,
                    const Color(0xFF16A34A), const Color(0xFF4ADE80), 2.4, -0.02),
              ],
            ),
            Positioned(
              top: 6 + drop * 120,
              right: 36,
              child: Opacity(
                opacity: (1 - drop).clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: drop * 6,
                  child: const Icon(Icons.monetization_on_rounded,
                      color: Color(0xFFFFC53D), size: 34),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PrayerArt extends StatelessWidget {
  const _PrayerArt({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) {
        // Progress sweeps 0 -> 1 and restarts, like a prayer window ticking by.
        final p = Curves.easeInOut.transform(t.value);
        final names = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
        final active = (p * 5).floor().clamp(0, 4);
        return Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 210,
              height: 210,
              child: CustomPaint(painter: _RingPainter(p, primary)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.mosque_rounded, size: 46, color: primary),
                const SizedBox(height: 4),
                Text(
                  names[active],
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                Text(
                  '${(1 - (p * 5 - active)).clamp(0.0, 1.0) * 100 ~/ 1}% of window left',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            Positioned(
              bottom: 2,
              child: Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == active ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == active ? primary : primary.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.p, this.color);

  final double p;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(10);
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = color.withValues(alpha: 0.15),
    );
    final within = (p * 5) % 1.0;
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * within,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [color, const Color(0xFFA3E635), color],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.p != p;
}

class _WeatherArt extends StatelessWidget {
  const _WeatherArt({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    // Cycles through sunny, rain and night so every sky is seen.
    final step = (t.value * 3).floor() % 3;
    final kind = [WeatherKind.clear, WeatherKind.rain, WeatherKind.clear][step];
    final isDay = step != 2;
    final label = ['Sunny', 'Rain', 'Clear night'][step];
    return WeatherBackdrop(
      kind: kind,
      isDay: isDay,
      borderRadius: BorderRadius.circular(36),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Text(
              '28°',
              style: TextStyle(
                color: Colors.white,
                fontSize: 64,
                height: 1,
                fontWeight: FontWeight.w200,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WishArt extends StatelessWidget {
  const _WishArt({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The cards swap places as if being dragged to re-rank.
    final swapped = t.value > 0.5;
    final items = [
      ('Headphones', Icons.headphones_rounded, const Color(0xFF059669)),
      ('New phone', Icons.smartphone_rounded, const Color(0xFFFB7185)),
      ('Trip', Icons.flight_takeoff_rounded, const Color(0xFF0EA5E9)),
    ];
    final order = swapped ? [1, 0, 2] : [0, 1, 2];

    return LayoutBuilder(
      builder: (context, box) {
        const h = 72.0;
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            for (var i = 0; i < 3; i++)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeInOutCubic,
                top: 8 + order.indexOf(i) * (h + 12),
                left: 12 + (swapped && i == 1 ? 0.0 : 0.0),
                right: 12,
                height: h,
                child: AnimatedScale(
                  scale: (swapped && i == 1) ? 1.04 : 1,
                  duration: const Duration(milliseconds: 500),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: items[i].$3.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: items[i].$3.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(items[i].$2, color: items[i].$3),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            items[i].$1,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ),
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: theme.colorScheme.primary,
                          child: Text(
                            '${order.indexOf(i) + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.drag_indicator_rounded, color: theme.colorScheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MemoriesArt extends StatelessWidget {
  const _MemoriesArt({required this.t});

  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // A small fan of photo cards that breathes, with a pin, a heart and a
    // play badge — the pieces of a memory.
    final cards = <(Color, Color, IconData, double)>[
      (const Color(0xFFBB8A52), const Color(0xFFD9B98A), Icons.landscape_rounded, -0.18),
      (const Color(0xFF6D9773), const Color(0xFF8FB596), Icons.restaurant_rounded, 0.0),
      (const Color(0xFF2E6B4F), const Color(0xFF4E8E6E), Icons.celebration_rounded, 0.18),
    ];
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) {
        final v = t.value * 2 * math.pi;
        return Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < cards.length; i++)
              Transform.translate(
                offset: Offset((i - 1) * 74.0, math.sin(v + i) * 7 - (i == 1 ? 6 : 0)),
                child: Transform.rotate(
                  angle: cards[i].$4 + math.sin(v + i) * 0.02,
                  child: Container(
                    width: 132,
                    height: 168,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [cards[i].$1, cards[i].$2],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(cards[i].$3,
                                color: Colors.white.withValues(alpha: 0.85), size: 34),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 7,
                          width: 70,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Location pin floating over the top card.
            Transform.translate(
              offset: Offset(64, -78 + math.sin(v) * 4),
              child: _Badge(Icons.place_rounded, const Color(0xFFE3524F)),
            ),
            Transform.translate(
              offset: Offset(-78, -58 + math.cos(v) * 4),
              child: _Badge(Icons.favorite_rounded, const Color(0xFFE3A338)),
            ),
            Transform.translate(
              offset: Offset(-6, 92 + math.sin(v * 1.2) * 3),
              child: _Badge(Icons.graphic_eq_rounded, primary),
            ),
          ],
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _ChoiceArt extends StatelessWidget {
  const _ChoiceArt({
    required this.prayer,
    required this.wishlist,
    required this.memories,
    required this.weather,
  });

  final bool prayer;
  final bool wishlist;
  final bool memories;
  final bool weather;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tabs = <AppTab>[
      AppTab.home,
      AppTab.finance,
      AppTab.tasks,
      if (prayer) AppTab.prayer,
      if (wishlist) AppTab.wishlist,
      if (memories) AppTab.memories,
      if (weather) AppTab.weather,
      AppTab.settings,
    ];
    return Center(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        i == 0 ? tabs[i].selectedIcon : tabs[i].icon,
                        color: i == 0
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                      Text(
                        tabs[i].label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: i == 0
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class _Choices extends StatelessWidget {
  const _Choices({
    required this.prayer,
    required this.wishlist,
    required this.memories,
    required this.weather,
    required this.location,
    required this.showLocation,
    required this.onPrayer,
    required this.onWishlist,
    required this.onMemories,
    required this.onWeather,
    required this.onLocation,
  });

  final bool prayer, wishlist, memories, weather, location, showLocation;
  final ValueChanged<bool> onPrayer, onWishlist, onMemories, onWeather, onLocation;

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, String sub, bool v, ValueChanged<bool> on) {
      return SwitchListTile(
        value: v,
        onChanged: on,
        secondary: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      );
    }

    return Column(
      children: [
        tile(Icons.mosque_rounded, 'Prayer times', 'Times, reminders, sunrise & sunset', prayer, onPrayer),
        tile(Icons.favorite_rounded, 'Wishlist', 'Wishes with photos, videos and priorities', wishlist, onWishlist),
        tile(Icons.auto_stories_rounded, 'Memories', 'A private scrapbook of your moments', memories, onMemories),
        tile(Icons.wb_cloudy_rounded, 'Weather tab', 'Full forecast page', weather, onWeather),
        if (showLocation)
          tile(Icons.my_location_rounded, 'Use my location',
              'Local weather and exact prayer times, kept in sync as you move', location, onLocation),
      ],
    );
  }
}
