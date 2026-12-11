import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/providers/core_providers.dart';
import '../application/reports_controller.dart';
import '../domain/sales_report.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(reportsControllerProvider.notifier);
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: notifier.startDate != null && notifier.endDate != null
          ? DateTimeRange(start: notifier.startDate!, end: notifier.endDate!)
          : null,
    );
    if (range != null) {
      await notifier.setCustomRange(range.start, range.end);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(reportsControllerProvider);
    final notifier = ref.read(reportsControllerProvider.notifier);
    final store = ref.watch(storeContextProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<ReportPeriod>(
                segments: ReportPeriod.values
                    .map((p) => ButtonSegment(value: p, label: Text(p.label)))
                    .toList(),
                selected: {notifier.currentPeriod},
                onSelectionChanged: (selection) {
                  final period = selection.first;
                  if (period == ReportPeriod.custom) {
                    _pickCustomRange(context, ref);
                  } else {
                    notifier.changePeriod(period);
                  }
                },
              ),
              if (notifier.currentPeriod == ReportPeriod.custom)
                OutlinedButton.icon(
                  onPressed: () => _pickCustomRange(context, ref),
                  icon: const Icon(Icons.date_range_outlined, size: 18),
                  label: Text(
                    notifier.startDate == null || notifier.endDate == null
                        ? 'Choose dates'
                        : '${notifier.startDate!.day}/${notifier.startDate!.month}/${notifier.startDate!.year} – '
                            '${notifier.endDate!.day}/${notifier.endDate!.month}/${notifier.endDate!.year}',
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Export placeholder: Connect CSV/PDF export endpoint in backend integration.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Export Report'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          reportAsync.when(
            loading: () => const LoadingView(message: 'Generating report...'),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () => notifier.refresh(),
            ),
            data: (report) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 1100
                        ? 4
                        : constraints.maxWidth >= 600
                            ? 2
                            : 1;
                    final width =
                        (constraints.maxWidth - (cols - 1) * AppSpacing.md) /
                            cols;
                    return Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        SizedBox(
                          width: width,
                          child: KpiCard(
                            title: '${report.period.label} Revenue',
                            value: CurrencyFormatter.format(
                              report.totalRevenue,
                              store: store,
                            ),
                            icon: Icons.trending_up_rounded,
                            iconColor: AppColors.success,
                            iconBackground: AppColors.successBg,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: KpiCard(
                            title: 'Products Sold',
                            value: '${report.unitsSold}',
                            icon: Icons.inventory_2_outlined,
                            iconColor: AppColors.warning,
                            iconBackground: AppColors.warningBg,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: KpiCard(
                            title: 'Total Transactions',
                            value: '${report.totalTransactions}',
                            icon: Icons.receipt_outlined,
                            iconColor: AppColors.info,
                            iconBackground: AppColors.infoBg,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: KpiCard(
                            title: 'Average Order Value',
                            value: CurrencyFormatter.format(
                              report.averageOrderValue,
                              store: store,
                            ),
                            icon: Icons.shopping_bag_outlined,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Revenue Chart (${report.period.label})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        height: 250,
                        child: LineChart(
                          LineChartData(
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
                                  reservedSize: 52,
                                  getTitlesWidget: (val, _) => Text(
                                    CurrencyFormatter.formatCompact(
                                      val,
                                      store: store,
                                    ),
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1,
                                  getTitlesWidget: (val, _) {
                                    final idx = val.toInt();
                                    if (idx < 0 ||
                                        idx >= report.revenueSeries.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        report.revenueSeries[idx].label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: List.generate(
                                  report.revenueSeries.length,
                                  (i) => FlSpot(
                                    i.toDouble(),
                                    report.revenueSeries[i].revenue,
                                  ),
                                ),
                                isCurved: true,
                                color: AppColors.primary,
                                barWidth: 3,
                                dotData: const FlDotData(show: true),
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: const Color(0x140F2942),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Paid Transaction History',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (report.transactions.isEmpty)
                        const Text('No paid transactions for this period.')
                      else
                        ...report.transactions.map(
                          (transaction) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.receipt_long_outlined),
                            title: Text(transaction.receiptNumber),
                            subtitle: Text(
                              '${DateFormatter.dateTime(transaction.createdAt)} · ${transaction.paymentMethod.label}',
                            ),
                            trailing: Text(
                              CurrencyFormatter.format(
                                transaction.grandTotal,
                                store: store,
                              ),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Best-Selling Products',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (report.bestSellingProducts.isEmpty)
                        const Text('No product sales data for this period.')
                      else if (isMobile)
                        Column(
                          children: report.bestSellingProducts
                              .map(
                                (p) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(p.productName),
                                  subtitle: Text(
                                    '${p.sku} · ${p.unitsSold} sold',
                                  ),
                                  trailing: Text(
                                    CurrencyFormatter.format(
                                      p.revenue,
                                      store: store,
                                    ),
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                ),
                              )
                              .toList(),
                        )
                      else
                        DataTable(
                          columns: const [
                            DataColumn(label: Text('Product')),
                            DataColumn(label: Text('SKU')),
                            DataColumn(
                              label: Text('Units Sold'),
                              numeric: true,
                            ),
                            DataColumn(label: Text('Revenue'), numeric: true),
                          ],
                          rows: report.bestSellingProducts
                              .map(
                                (p) => DataRow(
                                  cells: [
                                    DataCell(Text(p.productName)),
                                    DataCell(Text(p.sku)),
                                    DataCell(Text('${p.unitsSold}')),
                                    DataCell(
                                      Text(
                                        CurrencyFormatter.format(
                                          p.revenue,
                                          store: store,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
