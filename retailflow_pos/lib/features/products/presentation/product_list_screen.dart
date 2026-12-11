import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/search_filter_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../shared/providers/core_providers.dart';
import '../../categories/application/category_controller.dart';
import '../application/product_controller.dart';
import '../domain/product.dart';
import 'product_image_view.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListControllerProvider);
    final categoriesAsync = ref.watch(categoryControllerProvider);
    final store = ref.watch(storeContextProvider);
    final selectedCategory =
        ref.read(productListControllerProvider.notifier).selectedCategoryId;
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    final categoryDropdown = categoriesAsync.maybeWhen(
      data: (categories) => SizedBox(
        width: isMobile ? 200 : 210,
        child: DropdownButtonFormField<String?>(
          key: ValueKey(selectedCategory),
          initialValue: selectedCategory,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Category',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('All Categories'),
            ),
            ...categories.map(
              (c) => DropdownMenuItem<String?>(
                value: c.id,
                child: Text(c.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (value) {
            ref
                .read(productListControllerProvider.notifier)
                .filter(categoryId: value, clearCategory: value == null);
          },
        ),
      ),
      orElse: () => const SizedBox.shrink(),
    );

    return Padding(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SearchFilterBar(
            controller: _searchController,
            searchHint: 'Search by product name, SKU, or barcode...',
            onSearchChanged: (value) => ref
                .read(productListControllerProvider.notifier)
                .filter(search: value),
            filterWidget: categoryDropdown,
            trailingAction: FilledButton.icon(
              onPressed: () => context.go(RoutePaths.productCreate),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Product'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: productsAsync.when(
              loading: () => const LoadingView(message: 'Loading products...'),
              error: (error, _) => ErrorStateView(
                message: error.toString(),
                onRetry: () =>
                    ref.read(productListControllerProvider.notifier).refresh(),
              ),
              data: (products) {
                if (products.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products found',
                    description:
                        'Add a product or adjust your search and category filters.',
                    action: FilledButton.icon(
                      onPressed: () => context.go(RoutePaths.productCreate),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Product'),
                    ),
                  );
                }

                if (isMobile) {
                  return ListView.separated(
                    itemCount: products.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) => _ProductMobileCard(
                      product: products[index],
                      priceText: CurrencyFormatter.format(
                        products[index].sellingPrice,
                        store: store,
                      ),
                    ),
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
                          DataColumn(label: Text('Product')),
                          DataColumn(label: Text('SKU / Barcode')),
                          DataColumn(label: Text('Category')),
                          DataColumn(
                            label: Text('Selling Price'),
                            numeric: true,
                          ),
                          DataColumn(label: Text('Stock'), numeric: true),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: products.map((product) {
                          return DataRow(
                            onSelectChanged: (_) => context.go(
                              RoutePaths.productDetail(product.id),
                            ),
                            cells: [
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ProductImageView(
                                      width: 34,
                                      height: 34,
                                      imageUrl: product.imageUrl,
                                      borderRadius: AppSpacing.radiusSm,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 240,
                                      ),
                                      child: Text(
                                        product.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(
                                  product.barcode.isEmpty
                                      ? product.sku
                                      : '${product.sku} · ${product.barcode}',
                                ),
                              ),
                              DataCell(Text(product.categoryName)),
                              DataCell(
                                Text(
                                  CurrencyFormatter.format(
                                    product.sellingPrice,
                                    store: store,
                                  ),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              DataCell(_StockBadge(product: product)),
                              DataCell(
                                StatusBadge(
                                  label: product.status.label,
                                  tone: product.status == ProductStatus.active
                                      ? BadgeTone.success
                                      : BadgeTone.neutral,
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

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    if (product.isOutOfStock) {
      return const StatusBadge(
        label: 'Out of Stock (0)',
        tone: BadgeTone.error,
      );
    }
    if (product.isLowStock) {
      return StatusBadge(
        label: 'Low (${product.stockQuantity})',
        tone: BadgeTone.warning,
      );
    }
    return StatusBadge(
      label: '${product.stockQuantity} in stock',
      tone: BadgeTone.neutral,
    );
  }
}

class _ProductMobileCard extends StatelessWidget {
  const _ProductMobileCard({required this.product, required this.priceText});

  final Product product;
  final String priceText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      onTap: () => context.go(RoutePaths.productDetail(product.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProductImageView(
                width: 44,
                height: 44,
                imageUrl: product.imageUrl,
                borderRadius: AppSpacing.radiusSm,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  product.name,
                  style: textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(priceText, style: textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${product.sku} · ${product.categoryName}',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _StockBadge(product: product),
              const SizedBox(width: AppSpacing.xs),
              StatusBadge(
                label: product.status.label,
                tone: product.status == ProductStatus.active
                    ? BadgeTone.success
                    : BadgeTone.neutral,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
