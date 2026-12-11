import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/search_filter_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../shared/providers/core_providers.dart';
import '../../categories/application/category_controller.dart';
import '../../products/application/product_controller.dart';
import '../../products/domain/product.dart';
import '../../transactions/domain/transaction.dart';
import '../application/pos_controller.dart';
import 'widgets/checkout_dialog.dart';
import 'widgets/pos_cart_panel.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCheckoutModal({bool closeMobileSheet = false}) async {
    if (closeMobileSheet && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    final result = await showDialog<TransactionRecord?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CheckoutConfirmationDialog(),
    );
    if (result != null && mounted) {
      context.go(RoutePaths.posSuccess, extra: result);
    }
  }

  void _openMobileCartSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.85,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: PosCartPanel(
            onCheckoutPressed: () => _openCheckoutModal(closeMobileSheet: true),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListControllerProvider);
    final categoriesAsync = ref.watch(categoryControllerProvider);
    final cart = ref.watch(posControllerProvider);
    final store = ref.watch(storeContextProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    ref.listen<PosCartState>(posControllerProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.errorMessage!)));
      }
    });

    final catalogSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchFilterBar(
          controller: _searchController,
          searchHint: 'Scan barcode or search product / SKU...',
          onSearchChanged: (value) => setState(() => _searchQuery = value),
        ),
        const SizedBox(height: AppSpacing.sm),
        categoriesAsync.maybeWhen(
          data: (categories) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedCategoryId == null,
                    onSelected: (_) =>
                        setState(() => _selectedCategoryId = null),
                  ),
                ),
                ...categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text(c.name),
                      selected: _selectedCategoryId == c.id,
                      onSelected: (_) =>
                          setState(() => _selectedCategoryId = c.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: productsAsync.when(
            loading: () => const LoadingView(message: 'Loading catalog...'),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () =>
                  ref.read(productListControllerProvider.notifier).refresh(),
            ),
            data: (allProducts) {
              final q = _searchQuery.trim().toLowerCase();
              final filtered = allProducts.where((p) {
                if (p.status != ProductStatus.active) return false;
                final matchesCategory = _selectedCategoryId == null ||
                    p.categoryId == _selectedCategoryId;
                final matchesQuery = q.isEmpty ||
                    p.name.toLowerCase().contains(q) ||
                    p.sku.toLowerCase().contains(q) ||
                    p.barcode.toLowerCase().contains(q);
                return matchesCategory && matchesQuery;
              }).toList();

              if (filtered.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No matching products',
                  description: 'Try another search term or category.',
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 900
                      ? 4
                      : constraints.maxWidth >= 560
                          ? 3
                          : 2;

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: AppSpacing.sm,
                      mainAxisSpacing: AppSpacing.sm,
                      childAspectRatio: isMobile ? 0.95 : 1.15,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      return AppCard(
                        onTap: product.isOutOfStock
                            ? null
                            : () => ref
                                .read(posControllerProvider.notifier)
                                .addProduct(product),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  product.sku,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                StatusBadge(
                                  label: product.isOutOfStock
                                      ? 'Out'
                                      : '${product.stockQuantity}',
                                  tone: product.isOutOfStock
                                      ? BadgeTone.error
                                      : product.isLowStock
                                          ? BadgeTone.warning
                                          : BadgeTone.neutral,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                product.name,
                                style: Theme.of(context).textTheme.titleSmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  CurrencyFormatter.format(
                                    product.sellingPrice,
                                    store: store,
                                  ),
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                if (!product.isOutOfStock)
                                  const Icon(
                                    Icons.add_shopping_cart_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );

    if (isMobile) {
      final estTotal = cart.estimatedGrandTotal(store.taxRatePercent);
      return Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: catalogSection,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${cart.totalUnits} items in cart',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          CurrencyFormatter.format(estTotal, store: store),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _openMobileCartSheet,
                    icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                    label: const Text('View Cart'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 7, child: catalogSection),
          const SizedBox(width: AppSpacing.lg),
          SizedBox(
            width: 370,
            child: PosCartPanel(onCheckoutPressed: _openCheckoutModal),
          ),
        ],
      ),
    );
  }
}
