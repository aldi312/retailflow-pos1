import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/receipt_preview.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/store_settings.dart';
import '../application/transaction_controller.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.transactionId});

  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(transactionDetailProvider(transactionId));
    final settings = ref.watch(settingsControllerProvider).valueOrNull ??
        StoreSettings.defaults;
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => context.go(RoutePaths.transactions),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Back to Transactions'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              detailAsync.when(
                loading: () =>
                    const LoadingView(message: 'Loading transaction...'),
                error: (error, _) => ErrorStateView(
                  message: error.toString(),
                  onRetry: () =>
                      ref.invalidate(transactionDetailProvider(transactionId)),
                ),
                data: (txn) =>
                    ReceiptPreviewCard(transaction: txn, settings: settings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
