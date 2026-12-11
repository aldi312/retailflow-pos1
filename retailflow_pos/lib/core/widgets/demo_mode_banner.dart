import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../shared/providers/core_providers.dart';

class DemoModeBanner extends ConsumerWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDemo = ref.watch(appConfigProvider).useMockData;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs + 2,
      ),
      color: isDemo ? AppColors.warningBg : AppColors.surfaceMuted,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.science_outlined,
            size: 16,
            color: isDemo ? AppColors.warning : AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              isDemo
                  ? 'MOCK MODE — Sample data and simulated transactions are active.'
                  : 'API MODE — Data and transactions come from Django. API errors are shown; no mock fallback is used.',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isDemo ? AppColors.warning : AppColors.primary,
                  ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
