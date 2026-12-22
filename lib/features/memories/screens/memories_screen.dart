import 'package:flutter/material.dart';

import '../../../common/widgets/app_global_header.dart';
import '../../../core/constants/app_colors.dart';

/// Memories home. (Placeholder — full content lands in a later task.)
class MemoriesScreen extends StatelessWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const AppGlobalHeader(title: 'Memories'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_stories_rounded,
                  size: 56, color: AppColors.ink.withValues(alpha: 0.35)),
              const SizedBox(height: 16),
              Text('Your memories live here',
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'Save a moment with photos, a place and a few words.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
