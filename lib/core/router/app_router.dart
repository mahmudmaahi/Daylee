import 'package:get/get.dart';

import '../../common/widgets/exit_confirmation_wrapper.dart';
import '../../features/money_management/bindings/money_binding.dart';
import '../../features/money_management/screens/add_transaction_screen.dart';
import '../../features/money_management/screens/money_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/prayer_reminder/bindings/prayer_binding.dart';
import '../../features/prayer_reminder/screens/prayer_screen.dart';
import '../../features/profile/bindings/profile_binding.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/security/screens/app_lock_screen.dart';
import '../../features/security/screens/security_settings_screen.dart';
import '../../features/shell/shell_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/weather/weather_screen.dart';
import '../../features/tasks/bindings/tasks_binding.dart';
import '../../features/tasks/screens/tasks_screen.dart';
import '../../features/wishlist/bindings/wishlist_binding.dart';
import '../../features/wishlist/screens/wishlist_screen.dart';
import '../../features/memories/bindings/memories_binding.dart';
import '../../features/memories/screens/memories_screen.dart';

/// Named route constants
class AppRoutes {
  AppRoutes._();
  static const String splash = '/splash';
  static const String onboarding = '/welcome';

  /// The main app: the floating-nav shell that hosts every section.
  static const String dashboard = '/';
  static const String lock = '/lock';
  static const String money = '/finance';
  static const String transfer = '/finance/transfers';
  static const String wallets = '/finance/wallets';
  static const String savings = '/finance/savings';
  static const String addTransaction = '/money/add';
  static const String budget = '/money/budget';
  static const String prayer = '/prayer';
  static const String weather = '/weather';
  static const String wishlist = '/wishlist';
  static const String memories = '/memories';
  static const String tasks = '/tasks';
  static const String profile = '/profile';
  static const String securitySettings = '/profile/security';
}

/// GetX page route definitions with lazy-loaded bindings.
///
/// The sections that can live in the bottom bar (finance, prayers, weather,
/// wishlist, settings) are also routes, so they can be opened as a normal
/// page with a back button when they are hidden from the bar.
final List<GetPage> appPages = [
  GetPage(
    name: AppRoutes.splash,
    page: () => const SplashScreen(),
    transition: Transition.fadeIn,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.onboarding,
    page: () => const OnboardingScreen(),
    transition: Transition.fadeIn,
    transitionDuration: const Duration(milliseconds: 350),
  ),
  GetPage(
    name: AppRoutes.lock,
    page: () => const ExitConfirmationWrapper(child: AppLockScreen()),
    transition: Transition.fadeIn,
    transitionDuration: const Duration(milliseconds: 180),
  ),
  GetPage(
    name: AppRoutes.dashboard,
    page: () => const ShellScreen(),
    transition: Transition.fadeIn,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.money,
    page: () => const MoneyScreen(initialPageIndex: 0),
    binding: MoneyBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.transfer,
    page: () => const MoneyScreen(initialPageIndex: 2),
    binding: MoneyBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.wallets,
    page: () => const MoneyScreen(initialPageIndex: 1),
    binding: MoneyBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.savings,
    page: () => const MoneyScreen(initialPageIndex: 3),
    binding: MoneyBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.addTransaction,
    page: () => const AddTransactionScreen(),
    binding: MoneyBinding(),
    transition: Transition.downToUp,
    transitionDuration: const Duration(milliseconds: 250),
    fullscreenDialog: true,
  ),
  GetPage(
    name: AppRoutes.prayer,
    page: () => const PrayerScreen(),
    binding: PrayerBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.weather,
    page: () => const WeatherScreen(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.tasks,
    page: () => const TasksScreen(),
    binding: TasksBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.wishlist,
    page: () => const WishlistScreen(),
    binding: WishlistBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.memories,
    page: () => const MemoriesScreen(),
    binding: MemoriesBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.profile,
    page: () => const ProfileScreen(),
    bindings: [ProfileBinding(), MoneyBinding()],
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
  ),
  GetPage(
    name: AppRoutes.securitySettings,
    page: () => const SecuritySettingsScreen(),
    binding: ProfileBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 220),
  ),
];
