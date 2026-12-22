import 'package:flutter/material.dart';

import '../../data/services/storage_service.dart';

/// Every section that can appear in the bottom bar.
enum AppTab { home, finance, tasks, prayer, wishlist, memories, weather, settings }

extension AppTabX on AppTab {
  String get id => name;

  String get label => switch (this) {
    AppTab.home => 'Home',
    AppTab.finance => 'Finance',
    AppTab.tasks => 'Tasks',
    AppTab.prayer => 'Prayers',
    AppTab.wishlist => 'Wishlist',
    AppTab.memories => 'Memories',
    AppTab.weather => 'Weather',
    AppTab.settings => 'Settings',
  };

  String get description => switch (this) {
    AppTab.home => 'Your day at a glance',
    AppTab.finance => 'Wallets, spending, allowance and savings',
    AppTab.tasks => 'To-dos with dates, reminders and checklists',
    AppTab.prayer => 'Prayer times, sunrise & sunset and reminders',
    AppTab.wishlist => 'Things you want, ranked by priority',
    AppTab.memories => 'Your photos, places and moments, kept',
    AppTab.weather => 'Forecast for where you are',
    AppTab.settings => 'Profile, preferences, data and updates',
  };

  IconData get icon => switch (this) {
    AppTab.home => Icons.home_outlined,
    AppTab.finance => Icons.account_balance_wallet_outlined,
    AppTab.tasks => Icons.task_alt_rounded,
    AppTab.prayer => Icons.mosque_outlined,
    AppTab.wishlist => Icons.favorite_border_rounded,
    AppTab.memories => Icons.auto_stories_outlined,
    AppTab.weather => Icons.wb_cloudy_outlined,
    AppTab.settings => Icons.tune_rounded,
  };

  IconData get selectedIcon => switch (this) {
    AppTab.home => Icons.home_rounded,
    AppTab.finance => Icons.account_balance_wallet_rounded,
    AppTab.tasks => Icons.checklist_rtl_rounded,
    AppTab.prayer => Icons.mosque_rounded,
    AppTab.wishlist => Icons.favorite_rounded,
    AppTab.memories => Icons.auto_stories_rounded,
    AppTab.weather => Icons.wb_cloudy_rounded,
    AppTab.settings => Icons.tune_rounded,
  };

  /// Home and Settings can never be hidden: Settings is where the bar is
  /// configured and Home is where the app always opens.
  bool get isRequired => this == AppTab.home || this == AppTab.settings;
}

/// Which sections the bottom bar shows, and in what order. Stored on the
/// phone; changes notify [changes] so the bar updates immediately.
class NavConfig {
  NavConfig._();

  static const String _key = 'nav_tabs_v1';
  static const int maxTabs = 6;
  static const int minTabs = 2;

  /// New installs (and people upgrading) start here.
  static const List<AppTab> defaults = [
    AppTab.home,
    AppTab.finance,
    AppTab.tasks,
    AppTab.prayer,
    AppTab.wishlist,
    AppTab.settings,
  ];

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static List<AppTab> get enabled {
    final raw = StorageService.getString(_key);
    if (raw.isEmpty) return defaults;
    final tabs = <AppTab>[];
    for (final part in raw.split(',')) {
      final tab = AppTab.values.where((t) => t.id == part.trim()).firstOrNull;
      if (tab != null && !tabs.contains(tab)) tabs.add(tab);
    }
    return _sanitize(tabs);
  }

  static List<AppTab> _sanitize(List<AppTab> tabs) {
    final list = [...tabs];
    if (!list.contains(AppTab.home)) list.insert(0, AppTab.home);
    if (!list.contains(AppTab.settings)) list.add(AppTab.settings);
    return list.length > maxTabs ? list.sublist(0, maxTabs) : list;
  }

  static bool has(AppTab tab) => enabled.contains(tab);

  /// The prayer section doubles as the switch for every prayer feature
  /// (reminders, Home card, sunrise/sunset): off means nothing about prayer
  /// is shown or scheduled.
  ///
  /// This is a separate switch from the bar: hiding the Prayers tab keeps the
  /// Home card and the reminders; turning the feature off removes all of it.
  static const String _prayerKey = 'prayer_feature_v1';

  static bool get prayerEnabled =>
      StorageService.getBool(_prayerKey, fallback: true);

  static Future<void> setPrayerEnabled(bool value) async {
    await StorageService.setBool(_prayerKey, value);
    changes.value++;
  }

  static Future<void> save(List<AppTab> tabs) async {
    final clean = _sanitize(tabs);
    await StorageService.setString(_key, clean.map((t) => t.id).join(','));
    changes.value++;
  }
}
