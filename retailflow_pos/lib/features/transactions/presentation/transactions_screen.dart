import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../shared/providers/core_providers.dart';
import '../application/transaction_controller.dart';
import '../domain/transaction.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  Future<void> _pickDateRange(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(transactionListControllerProvider.notifier);
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: notifier.startDate != null && notifier.endDate != null
          ? DateTimeRange(start: notifier.startDate!, end: notifier.endDate!)
          : null,
    );
    if (range != null) {
      await notifier.filter(startDate: range.start, endDate: range.end);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txnsAsync = ref.watch(transactionListControllerProvider);
    final notifier = ref.read(transactionListControllerProvider.notifier);
    final store = ref.watch(storeContextProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return Padding(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickDateRange(context, ref),
                icon: const Icon(Icons.date_range_outlined, size: 18),
                label: Text(
                  notifier.startDate != null && notifier.endDate != null
                      ? '${DateFormatter.shortDate(notifier.startDate!)} - ${DateFormatter.shortDate(notifier.endDate!)}'
                      : 'Filter by Date',
                ),
              ),
              if (notifier.startDate != null)
                TextButton(
                  onPressed: () => notifier.filter(clearDates: true),
                  child: const Text('Clear Dates'),
                ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<PaymentStatus?>(
                  key: ValueKey(notifier.selectedStatus),
                  initialValue: notifier.selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'Payment Status',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<PaymentStatus?>(
                      value: null,
                      child: Text('All Statuses'),
                    ),
                    ...PaymentStatus.values.map(
                      (s) => DropdownMenuItem<PaymentStatus?>(
                        value: s,
                        child: Text(s.label),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    notifier.filter(status: value, clearStatus: value == null);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: txnsAsync.when(
              loading: () =>
                  const LoadingView(message: 'Loading transactions...'),
              error: (error, _) => ErrorStateView(
                message: error.toString(),
                onRetry: () => notifier.refresh(),
              ),
              data: (records) {
                if (records.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions found',
                    description:
                        'Completed sales and filtered receipts will appear here.',
                  );
                }

                if (isMobile) {
                  return ListView.separated(
                    itemCount: records.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final txn = records[index];
                      return AppCard(
                        onTap: () =>
                            context.go(RoutePaths.transactionDetail(txn.id)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  txn.receiptNumber,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  CurrencyFormatter.format(
                                    txn.grandTotal,
                                    store: store,
                                  ),
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${DateFormatter.dateTime(txn.createdAt)} · ${txn.cashierName}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                _PaymentStatusBadge(status: txn.paymentStatus),
                                const SizedBox(width: AppSpacing.xs),
                                StatusBadge(label: txn.paymentMethod.label),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }

                return AppCard(
                  padding: EdgeInsets.zero,
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: double.infinity,
                      child: DataTable(
                        showCheckboxColumn: false,
                        columns: const [
                          DataColumn(label: Text('Receipt #')),
                          DataColumn(label: Text('Date & Time')),
                          DataColumn(label: Text('Cashier')),
                          DataColumn(label: Text('Payment Method')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Total'), numeric: true),
                        ],
                        rows: records.map((txn) {
                          return DataRow(
                            onSelectChanged: (_) => context.go(
                              RoutePaths.transactionDetail(txn.id),
                            ),
                            cells: [
                              DataCell(
                                Text(
                                  txn.receiptNumber,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              DataCell(
                                Text(DateFormatter.dateTime(txn.createdAt)),
                              ),
                              DataCell(Text(txn.cashierName)),
                              DataCell(Text(txn.paymentMethod.label)),
                              DataCell(
                                _PaymentStatusBadge(status: txn.paymentStatus),
                              ),
                              DataCell(
                                Text(
                                  CurrencyFormatter.format(
                                    txn.grandTotal,
                                    store: store,
                                  ),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentStatusBadge extends StatelessWidget {
  const _PaymentStatusBadge({required this.status});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status) {
      PaymentStatus.paid => BadgeTone.success,
      PaymentStatus.pending => BadgeTone.warning,
      PaymentStatus.refunded => BadgeTone.info,
      PaymentStatus.voided => BadgeTone.error,
    };
    return StatusBadge(label: status.label, tone: tone);
  }
}
