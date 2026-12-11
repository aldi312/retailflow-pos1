import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_paths.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../shared/providers/core_providers.dart';
import '../application/product_controller.dart';
import '../domain/product.dart';
import 'product_image_view.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(productDetailProvider(productId));
    final store = ref.watch(storeContextProvider);
    final isMobile = ResponsiveBreakpoints.isMobile(context);

    return Padding(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: detailAsync.when(
        loading: () => const LoadingView(message: 'Loading product details...'),
        error: (error, _) => ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.invalidate(productDetailProvider(productId)),
        ),
        data: (product) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go(RoutePaths.products),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to Products'),
                  ),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.go(RoutePaths.productEdit(product.id)),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                        onPressed: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Delete Product',
                            message:
                                'Are you sure you want to delete "${product.name}"?',
                            confirmLabel: 'Delete',
                            isDestructive: true,
                          );
                          if (!ok || !context.mounted) return;
                          await ref
                              .read(productListControllerProvider.notifier)
                              .deleteProduct(product.id);
                          if (context.mounted) context.go(RoutePaths.products);
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProductImageView(
                          width: 72,
                          height: 72,
                          imageUrl: product.imageUrl,
                          borderRadius: AppSpacing.radiusMd,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  StatusBadge(label: product.categoryName),
                                  StatusBadge(
                                    label: product.status.label,
                                    tone: product.status == ProductStatus.active
                                        ? BadgeTone.success
                                        : BadgeTone.neutral,
                                  ),
                                  if (product.isOutOfStock)
                                    const StatusBadge(
                                      label: 'Out of Stock',
                                      tone: BadgeTone.error,
                                    )
                                  else if (product.isLowStock)
                                    const StatusBadge(
                                      label: 'Low Stock',
                                      tone: BadgeTone.warning,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.xl,
                      runSpacing: AppSpacing.md,
                      children: [
                        _DetailItem(label: 'SKU', value: product.sku),
                        _DetailItem(
                          label: 'Barcode',
                          value:
                              product.barcode.isEmpty ? '—' : product.barcode,
                        ),
                        _DetailItem(
                          label: 'Selling Price',
                          value: CurrencyFormatter.format(
                            product.sellingPrice,
                            store: store,
                          ),
                        ),
                        _DetailItem(
                          label: 'Cost Price',
                          value: CurrencyFormatter.format(
                            product.costPrice,
                            store: store,
                          ),
                        ),
                        _DetailItem(
                          label: 'Stock Quantity',
                          value: '${product.stockQuantity} units',
                        ),
                        _DetailItem(
                          label: 'Low-Stock Threshold',
                          value: '${product.lowStockThreshold} units',
                        ),
                      ],
                    ),
                    if (product.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Description',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        product.description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xxs),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
