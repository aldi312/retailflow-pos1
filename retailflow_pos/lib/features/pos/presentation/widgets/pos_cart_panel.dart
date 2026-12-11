import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/providers/core_providers.dart';
import '../../../transactions/domain/transaction.dart';
import '../../application/pos_controller.dart';
import '../../domain/pos_models.dart';

class PosCartPanel extends ConsumerWidget {
  const PosCartPanel({super.key, required this.onCheckoutPressed});

  final VoidCallback onCheckoutPressed;

  Future<void> _showDiscountDialog(
    BuildContext context,
    WidgetRef ref,
    PosCartState cart,
  ) async {
    var type = cart.discountType;
    final valueController = TextEditingController(
      text: cart.discountValue > 0 ? cart.discountValue.toString() : '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Apply Cart Discount'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<DiscountType>(
                  segments: const [
                    ButtonSegment(
                      value: DiscountType.fixed,
                      label: Text('Fixed Amount'),
                    ),
                    ButtonSegment(
                      value: DiscountType.percentage,
                      label: Text('Percentage (%)'),
                    ),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) =>
                      setModalState(() => type = s.first),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: valueController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: type == DiscountType.percentage
                        ? 'Discount (%)'
                        : 'Discount Amount',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                ref
                    .read(posControllerProvider.notifier)
                    .setDiscount(type: DiscountType.fixed, value: 0);
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Remove'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final parsed = double.tryParse(valueController.text.trim()) ?? 0;
      ref
          .read(posControllerProvider.notifier)
          .setDiscount(type: type, value: parsed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(posControllerProvider);
    final store = ref.watch(storeContextProvider);
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(posControllerProvider.notifier);

    final estTax = cart.estimatedTax(store.taxRatePercent);
    final estTotal = cart.estimatedGrandTotal(store.taxRatePercent);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Current Cart (${cart.totalUnits})',
                  style: textTheme.titleMedium,
                ),
                if (cart.items.isNotEmpty)
                  TextButton(
                    onPressed: notifier.clearCart,
                    child: const Text('Clear'),
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: cart.items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.shopping_cart_outlined,
                            size: 36,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text('Cart is empty', style: textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Tap products on the left to add items to this sale.',
                            style: textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, __) => const Divider(height: 12),
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product.name,
                                  style: textTheme.titleSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${CurrencyFormatter.format(item.product.sellingPrice, store: store)} each',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Decrease quantity',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.remove_circle_outline_rounded,
                                  size: 20,
                                ),
                                onPressed: () => notifier.updateQuantity(
                                  item.product.id,
                                  item.quantity - 1,
                                ),
                              ),
                              SizedBox(
                                width: 26,
                                child: Text(
                                  '${item.quantity}',
                                  textAlign: TextAlign.center,
                                  style: textTheme.titleSmall,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Increase quantity',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 20,
                                ),
                                onPressed:
                                    item.quantity >= item.product.stockQuantity
                                        ? null
                                        : () => notifier.updateQuantity(
                                              item.product.id,
                                              item.quantity + 1,
                                            ),
                              ),
                            ],
                          ),
                          SizedBox(
                            width: 72,
                            child: Text(
                              CurrencyFormatter.format(
                                item.lineTotal,
                                store: store,
                              ),
                              textAlign: TextAlign.right,
                              style: textTheme.titleSmall,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove item',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            onPressed: () =>
                                notifier.removeItem(item.product.id),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SummaryRow(
                  label: 'Subtotal',
                  value: CurrencyFormatter.format(cart.subtotal, store: store),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: cart.items.isEmpty
                          ? null
                          : () => _showDiscountDialog(context, ref, cart),
                      child: Row(
                        children: [
                          Text(
                            'Discount',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.accentBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: AppColors.accentBlue,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '-${CurrencyFormatter.format(cart.discountAmount, store: store)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: cart.discountAmount > 0
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _SummaryRow(
                  label: 'Est. Tax (${store.taxRatePercent}%)',
                  value: CurrencyFormatter.format(estTax, store: store),
                ),
                const SizedBox(height: AppSpacing.xs),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Estimated Total', style: textTheme.titleMedium),
                    Text(
                      CurrencyFormatter.format(estTotal, store: store),
                      style: textTheme.headlineMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<PaymentMethod>(
                  key: ValueKey(cart.paymentMethod),
                  initialValue: cart.paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Payment Method',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: PaymentMethod.values
                      .map(
                        (m) => DropdownMenuItem(value: m, child: Text(m.label)),
                      )
                      .toList(),
                  onChanged: (method) {
                    if (method != null) notifier.setPaymentMethod(method);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: cart.items.isEmpty || cart.isSubmitting
                      ? null
                      : onCheckoutPressed,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: Text(
                    cart.isSubmitting
                        ? 'Processing...'
                        : 'Checkout (${CurrencyFormatter.format(estTotal, store: store)})',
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
