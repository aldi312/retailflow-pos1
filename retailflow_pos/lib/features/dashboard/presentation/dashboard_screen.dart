import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/core_providers.dart';
import '../../auth/application/auth_controller.dart';
import '../../transactions/domain/transaction.dart';
import '../application/dashboard_controller.dart';
import '../domain/dashboard_summary.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardControllerProvider);
    final store = ref.watch(storeContextProvider);
    final role =
        ref.watch(authControllerProvider).user?.role ?? UserRole.cashier;
    final canViewSales =
        role == UserRole.ownerAdmin || role == UserRole.cashier;
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return summaryAsync.when(
      loading: () => const LoadingView(message: 'Loading business overview...'),
      error: (err, _) => ErrorStateView(
        message: err.toString(),
        onRetry: () => ref.read(dashboardControllerProvider.notifier).refresh(),
      ),
      data: (summary) => RefreshIndicator(
        onRefresh: () =>
            ref.read(dashboardControllerProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Quick Action Shortcuts
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (role == UserRole.ownerAdmin || role == UserRole.cashier)
                    FilledButton.icon(
                      onPressed: () => context.go(RoutePaths.pos),
                      icon: const Icon(Icons.point_of_sale_rounded, size: 18),
                      label: const Text('Open POS'),
                    ),
                  if (role == UserRole.ownerAdmin ||
                      role == UserRole.inventoryStaff)
                    OutlinedButton.icon(
                      onPressed: () => context.go(RoutePaths.productCreate),
                      icon: const Icon(Icons.add_box_outlined, size: 18),
                      label: const Text('Add Product'),
                    ),
                  if (role == UserRole.ownerAdmin ||
                      role == UserRole.inventoryStaff)
                    OutlinedButton.icon(
                      onPressed: () => context.go(RoutePaths.inventory),
                      icon: const Icon(Icons.warehouse_outlined, size: 18),
                      label: const Text('Adjust Stock'),
                    ),
                  if (role == UserRole.ownerAdmin)
                    OutlinedButton.icon(
                      onPressed: () => context.go(RoutePaths.reports),
                      icon: const Icon(Icons.bar_chart_rounded, size: 18),
                      label: const Text('View Reports'),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // KPI Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 920
                      ? 4
                      : width >= 540
                          ? 2
                          : 1;
                  final cardWidth =
                      (width - (columns - 1) * AppSpacing.md) / columns;

                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: [
                      if (canViewSales)
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: 'Sales Today',
                            value: CurrencyFormatter.format(
                              summary.totalSales,
                              store: store,
                            ),
                            subtitle: 'Paid transactions · Today',
                            icon: Icons.payments_outlined,
                            iconColor: AppColors.success,
                            iconBackground: AppColors.successBg,
                          ),
                        ),
                      if (canViewSales)
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: 'Transactions Today',
                            value: '${summary.transactionCount}',
                            subtitle: 'Paid transactions',
                            icon: Icons.receipt_long_outlined,
                            iconColor: AppColors.info,
                            iconBackground: AppColors.infoBg,
                          ),
                        ),
                      if (canViewSales)
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: 'Units Sold Today',
                            value: '${summary.unitsSold}',
                            subtitle: 'Items in paid sales',
                            icon: Icons.shopping_bag_outlined,
                          ),
                        ),
                      SizedBox(
                        width: cardWidth,
                        child: KpiCard(
                          title: 'Total Products',
                          value: '${summary.totalProducts}',
                          subtitle: 'Active catalog SKUs',
                          icon: Icons.inventory_2_outlined,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: KpiCard(
                          title: 'Low-Stock Products',
                          value: '${summary.lowStockCount}',
                          subtitle: 'Needs restocking attention',
                          icon: Icons.warning_amber_rounded,
                          iconColor: summary.lowStockCount > 0
                              ? AppColors.warning
                              : AppColors.success,
                          iconBackground: summary.lowStockCount > 0
                              ? AppColors.warningBg
                              : AppColors.successBg,
                          onTap: role == UserRole.ownerAdmin ||
                                  role == UserRole.inventoryStaff
                              ? () => context.go(RoutePaths.inventory)
                              : null,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              if (canViewSales) ...[
                // Sales chart and transaction history are limited to sales roles.
                if (isMobile || MediaQuery.sizeOf(context).width < 1024) ...[
                  _SalesChartCard(summary: summary),
                  const SizedBox(height: AppSpacing.md),
                  _RecentTransactionsCard(summary: summary),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _SalesChartCard(summary: summary),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        flex: 5,
                        child: _RecentTransactionsCard(summary: summary),
                      ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.lg),
              ],
              _LowStockProductsCard(
                summary: summary,
                canOpenInventory: role != UserRole.cashier,
              ),
              const SizedBox(height: AppSpacing.md),
              _RecentStockMovementsCard(summary: summary),
            ],
          ),
        ),
      ),
    );
  }
}

class _SalesChartCard extends ConsumerWidget {
  const _SalesChartCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeContextProvider);
    final points = summary.salesTrend;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Sales Trend',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Daily gross revenue overview',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 240,
            child: points.isEmpty
                ? const Center(child: Text('No chart data available'))
                : BarChart(
                    BarChartData(
                      gridData: const FlGridData(
                        show: true,
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 48,
                            getTitlesWidget: (value, _) => Text(
                              CurrencyFormatter.formatCompact(
                                value,
                                store: store,
                              ),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, _) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= points.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  points[idx].label,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(
                        points.length,
                        (index) => BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: points[index].amount,
                              width: 22,
                              color: AppColors.primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecentTransactionsCard extends ConsumerWidget {
  const _RecentTransactionsCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeContextProvider);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Transactions',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextButton(
                onPressed: () => context.go(RoutePaths.transactions),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (summary.recentTransactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text('No recent transactions recorded.'),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: summary.recentTransactions.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final txn = summary.recentTransactions[index];
                return InkWell(
                  onTap: () => context.go(RoutePaths.transactionDetail(txn.id)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              txn.receiptNumber,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              '${txn.paymentMethod.label} · ${_jakartaDateTime(txn.createdAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(
                              txn.grandTotal,
                              store: store,
                            ),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          StatusBadge(
                            label: txn.paymentStatus.label,
                            tone: txn.paymentStatus == PaymentStatus.paid
                                ? BadgeTone.success
                                : BadgeTone.info,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _LowStockProductsCard extends StatelessWidget {
  const _LowStockProductsCard({
    required this.summary,
    required this.canOpenInventory,
  });

  final DashboardSummary summary;
  final bool canOpenInventory;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Low-Stock Products',
                  style: Theme.of(context).textTheme.titleMedium),
              if (canOpenInventory)
                TextButton(
                  onPressed: () => context.go(RoutePaths.inventory),
                  child: const Text('Open Inventory'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (summary.lowStockProducts.isEmpty)
            Text(
              summary.lowStockCount == 0
                  ? 'No products are at or below the restock threshold.'
                  : 'No low-stock products on the first page.',
            )
          else
            ...summary.lowStockProducts.map(
              (item) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.productName),
                subtitle: Text('${item.sku} · ${item.categoryName}'),
                trailing: Text(
                  '${item.currentStock} / ${item.lowStockThreshold}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentStockMovementsCard extends StatelessWidget {
  const _RecentStockMovementsCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Recent Stock Activity',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          if (summary.recentStockMovements.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text('No stock activity recorded.'),
            )
          else
            ...summary.recentStockMovements.map(
              (movement) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  movement.quantityDelta > 0
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: movement.quantityDelta > 0
                      ? AppColors.success
                      : AppColors.warning,
                ),
                title: Text(movement.productName),
                subtitle: Text(
                  '${movement.reason} · ${_jakartaDateTime(movement.createdAt)}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${movement.quantityDelta > 0 ? '+' : ''}${movement.quantityDelta}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text('Stock ${movement.resultingStock}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _jakartaDateTime(DateTime value) {
  final jakartaTime = value.toUtc().add(const Duration(hours: 7));
  return DateFormat('dd/MM/yyyy HH:mm', 'id_ID').format(jakartaTime);
}
