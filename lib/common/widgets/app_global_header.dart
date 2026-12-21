import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import 'app_logo.dart';

/// Top bar of every main page: the page title with the DayLee mark.
class AppGlobalHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppGlobalHeader({
    super.key,
    this.title,
    this.showBottomDivider = false,
    this.actions = const [],
  });

  final String? title;
  final bool showBottomDivider;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      // A page opened on its own (a section that is not in the bar) gets a
      // back arrow; pages inside the bar do not.
      automaticallyImplyLeading: ModalRoute.of(context)?.canPop ?? false,
      toolbarHeight: 64,
      titleSpacing: AppSpacing.xl,
      title: title == null
          ? const AppLogo(size: 30)
          : Row(
              children: [
                AppLogo(size: 28, showName: false),
                const SizedBox(width: 10),
                Text(
                  title!,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
      actions: [...actions, const SizedBox(width: AppSpacing.sm)],
    );
  }
}
