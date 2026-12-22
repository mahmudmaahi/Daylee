
import 'package:get/get.dart';

import '../../core/nav/nav_config.dart';
import '../../core/router/app_router.dart';
import '../../data/services/storage_service.dart';
import '../money_management/controllers/money_controller.dart';

/// Which section of the app is on screen. Sections live inside the shell so
/// switching is instant and each keeps its scroll position.
class ShellController extends GetxController {
  static ShellController? get maybeFind =>
      Get.isRegistered<ShellController>() ? Get.find<ShellController>() : null;

  final tabs = <AppTab>[].obs;
  final index = 0.obs;

  AppTab get current => tabs[index.value.clamp(0, tabs.length - 1).toInt()];

  @override
  void onInit() {
    super.onInit();
    tabs.assignAll(NavConfig.enabled);
    NavConfig.changes.addListener(_onNavChanged);
  }

  @override
  void onClose() {
    NavConfig.changes.removeListener(_onNavChanged);
    super.onClose();
  }

  void _onNavChanged() {
    final keep = tabs.isEmpty ? AppTab.home : current;
    tabs.assignAll(NavConfig.enabled);
    final i = tabs.indexOf(keep);
    index.value = i >= 0 ? i : 0;
  }

  void select(int i) {
    if (i < 0 || i >= tabs.length) return;
    index.value = i;
  }

  void selectTab(AppTab tab) {
    final i = tabs.indexOf(tab);
    if (i >= 0) select(i);
  }

  /// Opens a section from anywhere in the app. Sections hidden from the bar
  /// open as a normal page with a back button instead.
  static void open(AppTab tab, {int? financePage}) {
    if (financePage != null && Get.isRegistered<MoneyController>()) {
      Get.find<MoneyController>().setPageIndex(financePage);
    }
    final shell = maybeFind;
    if (shell != null && shell.tabs.contains(tab)) {
      // Pop any page sitting above the shell first.
      Get.until((route) => route.settings.name == AppRoutes.dashboard);
      shell.selectTab(tab);
      return;
    }
    final route = switch (tab) {
      AppTab.home => AppRoutes.dashboard,
      AppTab.finance => AppRoutes.money,
      AppTab.prayer => AppRoutes.prayer,
      AppTab.tasks => AppRoutes.tasks,
      AppTab.wishlist => AppRoutes.wishlist,
      AppTab.memories => AppRoutes.memories,
      AppTab.weather => AppRoutes.weather,
      AppTab.settings => AppRoutes.profile,
    };
    Get.toNamed(route);
  }

  static bool get onboardingDone =>
      StorageService.getBool('onboarding_done_v1');
}
