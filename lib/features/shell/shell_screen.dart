import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../common/widgets/glass_nav_bar.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/nav/nav_config.dart';
import '../../data/repositories/prayer_repository.dart';
import '../../core/bootstrap.dart';
import '../dashboard/controllers/dashboard_controller.dart';
import '../dashboard/screens/dashboard_screen.dart';
import '../money_management/controllers/money_controller.dart';
import '../money_management/screens/money_screen.dart';
import '../prayer_reminder/controllers/prayer_controller.dart';
import '../prayer_reminder/screens/prayer_screen.dart';
import '../profile/controllers/profile_controller.dart';
import '../profile/screens/profile_screen.dart';
import '../weather/weather_screen.dart';
import '../memories/controllers/memories_controller.dart';
import '../memories/screens/memories_screen.dart';
import '../tasks/controllers/tasks_controller.dart';
import '../tasks/screens/tasks_screen.dart';
import '../wishlist/controllers/wishlist_controller.dart';
import '../wishlist/screens/wishlist_screen.dart';
import 'shell_controller.dart';

/// Root of the signed-in app: the selected section plus the floating glass
/// navigation bar.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final ShellController _shell;
  late final AnimationController _fade;
  final _visited = <AppTab>{};
  Timer? _locationTimer;

  @override
  void initState() {
    super.initState();
    _shell = Get.isRegistered<ShellController>()
        ? Get.find<ShellController>()
        : Get.put(ShellController(), permanent: true);
    _ensureControllers();
    NavConfig.changes.addListener(_ensureControllers);
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1,
    );
    WidgetsBinding.instance.addObserver(this);
    // Keep prayer times and weather matched to where the phone is.
    _locationTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      AppBootstrap.syncLocation();
    });
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    NavConfig.changes.removeListener(_ensureControllers);
    WidgetsBinding.instance.removeObserver(this);
    _fade.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) AppBootstrap.syncLocation();
  }

  /// Controllers exist only for the sections that are switched on.
  void _ensureControllers() {
    if (!Get.isRegistered<PrayerRepository>()) {
      Get.put(PrayerRepository(), permanent: true);
    }
    void put<T extends GetxController>(T Function() build) {
      if (!Get.isRegistered<T>()) Get.put<T>(build(), permanent: true);
    }

    put(DashboardController.new);
    put(ProfileController.new);
    final tabs = NavConfig.enabled;
    if (tabs.contains(AppTab.finance) || !Get.isRegistered<MoneyController>()) {
      put(MoneyController.new);
    }
    if (NavConfig.prayerEnabled) put(PrayerController.new);
    if (tabs.contains(AppTab.wishlist)) put(WishlistController.new);
    if (tabs.contains(AppTab.tasks)) put(TasksController.new);
    if (tabs.contains(AppTab.memories)) put(MemoriesController.new);
    if (Get.isRegistered<PrayerController>() && !NavConfig.prayerEnabled) {
      Get.delete<PrayerController>(force: true);
    }
  }

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.home => const DashboardScreen(),
    AppTab.finance => const MoneyScreen(),
    AppTab.prayer => const PrayerScreen(),
    AppTab.tasks => const TasksScreen(),
    AppTab.wishlist => const WishlistScreen(),
    AppTab.memories => const MemoriesScreen(),
    AppTab.weather => const WeatherScreen(),
    AppTab.settings => const ProfileScreen(),
  };

  Future<void> _onBack() async {
    if (_shell.index.value != 0) {
      _shell.select(0);
      return;
    }
    final exit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: AlertDialog(
          title: const Text('Exit DayLee?'),
          content: const Text('Are you sure you want to close the app?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Stay'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
              child: const Text('Exit'),
            ),
          ],
        ),
      ),
    );
    if (exit == true) SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Pages leave room for the floating bar through MediaQuery padding, so
    // their lists and floating buttons clear it automatically.
    final navSpace =
        GlassNavBar.height + GlassNavBar.bottomGap + AppSpacing.sm;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        extendBody: true,
        body: Obx(() {
          final tabs = _shell.tabs.toList();
          final index = _shell.index.value.clamp(0, tabs.length - 1).toInt();
          _visited.add(tabs[index]);
          return Stack(
            children: [
              MediaQuery(
                data: mq.copyWith(
                  padding: mq.padding.copyWith(bottom: mq.padding.bottom + navSpace),
                  viewPadding: mq.viewPadding.copyWith(
                    bottom: mq.viewPadding.bottom + navSpace,
                  ),
                ),
                child: FadeTransition(
                  opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
                  child: IndexedStack(
                    index: index,
                    children: [
                      for (final t in tabs)
                        _visited.contains(t)
                            ? KeyedSubtree(key: ValueKey(t), child: _page(t))
                            : const SizedBox.shrink(),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: GlassNavBar(
                  tabs: tabs,
                  index: index,
                  onSelected: (i) {
                    _fade.forward(from: 0.35);
                    _shell.select(i);
                  },
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
