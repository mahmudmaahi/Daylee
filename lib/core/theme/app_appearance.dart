import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'app_components.dart';
import 'app_theme.dart';
import 'app_theme_tokens.dart';
import 'dark_theme.dart';

/// Builds the app theme. The look is fixed (it follows the phone's light/dark
/// setting); there is no per-user colour, font or density customisation.
class AppAppearance {
  AppAppearance._();

  static final ValueNotifier<int> _appearanceVersion = ValueNotifier<int>(0);

  static ValueNotifier<int> get appearanceListenable => _appearanceVersion;

  /// Rebuilds the whole app (used after the currency changes).
  static void notifyAppearanceChanged() {
    _appearanceVersion.value++;
  }

  static ThemeData buildTheme({required bool isDark}) {
    final base = isDark ? darkTheme : lightTheme;
    final tokens = isDark ? AppThemeTokens.dark : AppThemeTokens.light;
    return applyModernComponents(base.copyWith(extensions: [tokens]), isDark);
  }
}

extension AppGradientX on BuildContext {
  /// Brand gradient used by hero cards.
  LinearGradient get heroGradient => AppColors.balanceRefinedGradient;
}
