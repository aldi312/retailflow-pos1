import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../shared/widgets/receipt_preview.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/store_settings.dart';
import '../../transactions/domain/transaction.dart';
import '../application/pos_controller.dart';

class TransactionSuccessScreen extends ConsumerWidget {
  const TransactionSuccessScreen({super.key, this.transaction});

  final TransactionRecord? transaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txn = transaction ?? ref.watch(posControllerProvider).lastTransaction;
    final settings = ref.watch(settingsControllerProvider).valueOrNull ??
        StoreSettings.defaults;
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    if (txn == null) {
      return Center(
        child: FilledButton(
          onPressed: () => context.go(RoutePaths.pos),
          child: const Text('Return to POS'),
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: const BoxDecoration(
                        color: AppColors.successBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 32,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Transaction Completed',
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Receipt ${txn.receiptNumber} recorded successfully.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => context.go(RoutePaths.pos),
                          icon: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 18,
                          ),
                          label: const Text('New Sale'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.go(RoutePaths.transactions),
                          icon: const Icon(
                            Icons.receipt_long_outlined,
                            size: 18,
                          ),
                          label: const Text('Transaction History'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ReceiptPreviewCard(transaction: txn, settings: settings),
            ],
          ),
        ),
      ),
    );
  }
}
