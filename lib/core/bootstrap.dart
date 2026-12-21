import 'package:get/get.dart';

import '../core/nav/nav_config.dart';
import '../features/dashboard/controllers/dashboard_controller.dart';
import '../features/prayer_reminder/controllers/prayer_controller.dart';
import '../features/shell/shell_controller.dart';
import '../data/repositories/prayer_repository.dart';
import '../data/services/notification_center.dart';
import '../data/services/notification_service.dart';
import '../data/services/prayer_notification_service.dart';
import '../data/services/storage_service.dart';
import '../data/services/task_reminder_service.dart';
import '../data/services/weather_service.dart';
import '../data/services/location_service.dart';

/// Work that must not delay the first frame: notification setup and
/// re-planning of every scheduled reminder.
class AppBootstrap {
  AppBootstrap._();

  static DateTime? _lastSync;
  static bool _running = false;

  static Future<void> afterFirstFrame() async {
    NotificationService.onTap = (payload) {
      if (payload == 'prayer') {
        ShellController.open(AppTab.prayer);
      } else if (payload == 'finance') {
        ShellController.open(AppTab.finance);
      } else if (payload == 'tasks') {
        ShellController.open(AppTab.tasks);
      }
    };
    await NotificationService.initialize();
    await resync(force: true);
  }

  /// Re-reads the phone's position (throttled) and, when it is somewhere new,
  /// refreshes weather, prayer times and every scheduled reminder.
  static Future<void> syncLocation({bool force = false}) async {
    if (!LocationService.enabled) return;
    final moved = await LocationService.autoSync(force: force);
    if (!moved) return;
    await WeatherService.load(force: true);
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().refreshAll();
    }
    if (Get.isRegistered<PrayerController>()) {
      Get.find<PrayerController>().refreshTimes();
    }
    await resync(force: true, skipLocation: true);
  }

  /// Rebuilds all scheduled notifications. Called on start and whenever the
  /// app returns to the foreground (so the rolling prayer-time window keeps
  /// moving forward and changed permissions are picked up).
  static Future<void> resync({
    bool force = false,
    bool skipLocation = false,
  }) async {
    if (_running) return;
    final last = _lastSync;
    if (!force && last != null && DateTime.now().difference(last).inMinutes < 5) {
      return;
    }
    _running = true;
    try {
      if (!skipLocation && LocationService.enabled) {
        // Quietly follow the phone: new city -> new prayer times and weather.
        final moved = await LocationService.autoSync(force: force);
        if (moved) await WeatherService.load(force: true);
      }
      if (NotificationCenter.masterEnabled) {
        if (!StorageService.getBool('notif_permission_asked')) {
          await NotificationService.requestPermission();
          await StorageService.setBool('notif_permission_asked', true);
        }
        await PrayerNotificationService.syncAll(
          customPrayers: Get.find<PrayerRepository>().getAllPrayers(),
          // No prayer section in the bar = no prayer reminders at all.
          muteAll: StorageService.getBool('prayer_mute_all_v1') ||
              !NavConfig.prayerEnabled,
        );
      } else {
        await NotificationService.cancelAll();
      }
      await NotificationCenter.syncDailyReminder();
      if (NotificationCenter.masterEnabled) await TaskReminderService.syncAll();
      _lastSync = DateTime.now();

      if (LocationService.enabled) {
        // Warm the weather cache in the background.
        await WeatherService.load();
      }
    } catch (_) {
      // Scheduling problems must never crash the app.
    } finally {
      _running = false;
    }
  }
}
