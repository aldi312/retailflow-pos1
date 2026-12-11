import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/search_filter_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../application/inventory_controller.dart';
import '../domain/inventory_models.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAdjustmentDialog(
    InventoryItem item, {
    StockAdjustmentType initialType = StockAdjustmentType.stockIn,
  }) async {
    final formKey = GlobalKey<FormState>();
    final qtyController = TextEditingController(text: '10');
    final reasonController = TextEditingController();
    var selectedType = initialType;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text('Adjust Stock · ${item.sku}'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.productName,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Current Stock: ${item.currentStock} units',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SegmentedButton<StockAdjustmentType>(
                    segments: StockAdjustmentType.values
                        .map(
                          (type) => ButtonSegment(
                            value: type,
                            label: Text(type.label),
                          ),
                        )
                        .toList(),
                    selected: {selectedType},
                    onSelectionChanged: (selection) {
                      setModalState(() => selectedType = selection.first);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        Validators.positiveInt(v, label: 'Adjustment quantity'),
                    decoration: const InputDecoration(labelText: 'Quantity'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: reasonController,
                    validator: (v) =>
                        Validators.requiredField(v, label: 'Reason'),
                    decoration: const InputDecoration(
                      labelText: 'Reason (e.g., Supplier Restock, Damaged)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Apply Adjustment'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(inventoryControllerProvider.notifier).adjustStock(
            StockAdjustmentInput(
              productId: item.productId,
              type: selectedType,
              quantity: int.parse(qtyController.text.trim()),
              reason: reasonController.text,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock adjustment applied.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryControllerProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return DefaultTabController(
      length: 2,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Current Stock'),
                Tab(text: 'Movement History'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: inventoryAsync.when(
                loading: () =>
                    const LoadingView(message: 'Loading inventory...'),
                error: (error, _) => ErrorStateView(
                  message: error.toString(),
                  onRetry: () =>
                      ref.read(inventoryControllerProvider.notifier).refresh(),
                ),
                data: (data) => TabBarView(
                  children: [
                    _StockLevelsTab(
                      data: data,
                      searchController: _searchController,
                      isMobile: isMobile,
                      onSearchChanged: (value) => ref
                          .read(inventoryControllerProvider.notifier)
                          .filter(search: value),
                      onLowStockToggle: (value) => ref
                          .read(inventoryControllerProvider.notifier)
                          .filter(lowStockOnly: value),
                      onAdjust: _openAdjustmentDialog,
                    ),
                    _MovementsTab(movements: data.movements),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockLevelsTab extends StatelessWidget {
  const _StockLevelsTab({
    required this.data,
    required this.searchController,
    required this.isMobile,
    required this.onSearchChanged,
    required this.onLowStockToggle,
    required this.onAdjust,
  });

  final InventoryState data;
  final TextEditingController searchController;
  final bool isMobile;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<bool> onLowStockToggle;
  final void Function(InventoryItem item, {StockAdjustmentType initialType})
      onAdjust;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchFilterBar(
          controller: searchController,
          searchHint: 'Search SKU or product...',
          onSearchChanged: onSearchChanged,
          filterWidget: FilterChip(
            label: const Text('Low-Stock Only'),
            selected: data.lowStockOnly,
            onSelected: onLowStockToggle,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: data.items.isEmpty
              ? const EmptyStateView(
                  icon: Icons.warehouse_outlined,
                  title: 'No matching stock items',
                  description: 'Adjust your search or low-stock filter.',
                )
              : ListView.separated(
                  itemCount: data.items.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = data.items[index];
                    return AppCard(
                      child: Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.sm,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: isMobile ? double.infinity : 340,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productName,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  '${item.sku} · ${item.categoryName} · Alert <= ${item.lowStockThreshold}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (item.isOutOfStock)
                                const StatusBadge(
                                  label: 'Out of Stock (0)',
                                  tone: BadgeTone.error,
                                )
                              else if (item.isLowStock)
                                StatusBadge(
                                  label: 'Low Stock (${item.currentStock})',
                                  tone: BadgeTone.warning,
                                )
                              else
                                StatusBadge(
                                  label: '${item.currentStock} units',
                                  tone: BadgeTone.success,
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => onAdjust(
                                  item,
                                  initialType: StockAdjustmentType.stockIn,
                                ),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text('Stock In'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => onAdjust(
                                  item,
                                  initialType: StockAdjustmentType.stockOut,
                                ),
                                icon: const Icon(
                                  Icons.remove_rounded,
                                  size: 16,
                                ),
                                label: const Text('Stock Out'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _MovementsTab extends StatelessWidget {
  const _MovementsTab({required this.movements});

  final List<StockMovement> movements;

  @override
  Widget build(BuildContext context) {
    if (movements.isEmpty) {
      return const EmptyStateView(
        icon: Icons.history_rounded,
        title: 'No stock movements recorded',
        description:
            'Stock-in, stock-out, and sales deductions will appear here.',
      );
    }

    return ListView.separated(
      itemCount: movements.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final m = movements[index];
        final isPositive = m.quantityDelta >= 0;
        return AppCard(
          child: Row(
            children: [
              Icon(
                isPositive
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: isPositive ? AppColors.success : AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.productName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${m.reason} · By ${m.performedBy} · ${DateFormatter.dateTime(m.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusBadge(
                    label: isPositive
                        ? '+${m.quantityDelta}'
                        : '${m.quantityDelta}',
                    tone: isPositive ? BadgeTone.success : BadgeTone.warning,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Bal: ${m.resultingStock}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
