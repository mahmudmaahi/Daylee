import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../common/widgets/daylee_sun_clock.dart';
import '../../core/app_info.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_router.dart';
import '../../core/security/app_lock_policy.dart';
import '../../data/services/storage_service.dart';

/// Shown once per cold start (the initial route). When the app is resumed
/// from memory the existing navigation stack is kept, so it never shows again.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _total = Duration(milliseconds: 2500);

  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _footerFade;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _total)..forward();

    _logoScale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.45, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.3, curve: Curves.easeOut),
    );
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.65, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.35, 0.65, curve: Curves.easeOutCubic),
          ),
        );
    _footerFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 0.9, curve: Curves.easeOut),
    );

    _timer = Timer(_total + const Duration(milliseconds: 150), _continue);
  }

  void _continue() {
    if (!mounted) return;
    final locked = StorageService.getBool(AppLockPolicy.enabledKey);

    // First launch ever: show the tour (main.dart marks people who already
    // had the app as done; they can replay it from Settings).
    if (!StorageService.getBool('onboarding_done_v1')) {
      Get.offAllNamed(AppRoutes.onboarding);
      return;
    }
    Get.offAllNamed(locked ? AppRoutes.lock : AppRoutes.dashboard);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFDDE8DB),
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.15),
              radius: 1.2,
              colors: [Color(0xFFEDF2EA), Color(0xFFDBE7D9), Color(0xFFC7D8C5)],
              stops: [0, 0.55, 1],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 5),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(34),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary
                              .withValues(alpha: 0.24 * _logoFade.value),
                          blurRadius: 48,
                          offset: const Offset(0, 18),
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Transform.scale(
                      scale: _logoScale.value,
                      child: DayleeSunClock(
                        size: 138,
                        progress: _controller.value,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                SlideTransition(
                  position: _textSlide,
                  child: FadeTransition(
                    opacity: _textFade,
                    child: Column(
                      children: [
                        const Text(
                          AppStrings.appName,
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your day, in one place',
                          style: TextStyle(
                            color: AppColors.lightTextSecondary,
                            fontSize: 15,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 4),
                FadeTransition(
                  opacity: _footerFade,
                  child: Column(
                    children: [
                      SizedBox(
                        width: 120,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            minHeight: 3,
                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                            valueColor: const AlwaysStoppedAnimation(
                              AppColors.accentPink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Version ${AppInfo.version}',
                        style: TextStyle(
                          color: AppColors.lightTextHint,
                          fontSize: 12,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
