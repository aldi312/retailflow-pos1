import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/providers/core_providers.dart';
import '../../../transactions/domain/transaction.dart';
import '../../application/pos_controller.dart';

class CheckoutConfirmationDialog extends ConsumerStatefulWidget {
  const CheckoutConfirmationDialog({super.key});

  @override
  ConsumerState<CheckoutConfirmationDialog> createState() =>
      _CheckoutConfirmationDialogState();
}

class _CheckoutConfirmationDialogState
    extends ConsumerState<CheckoutConfirmationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _tenderedController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final cart = ref.read(posControllerProvider);
    final store = ref.read(storeContextProvider);
    final estTotal = cart.estimatedGrandTotal(store.taxRatePercent);
    final retryAmount =
        ref.read(posControllerProvider.notifier).pendingAmountTendered;
    _tenderedController.text =
        (retryAmount ?? estTotal).toStringAsFixed(store.decimalDigits);
  }

  @override
  void dispose() {
    _tenderedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(posControllerProvider);
    final store = ref.watch(storeContextProvider);
    final estTotal = cart.estimatedGrandTotal(store.taxRatePercent);
    final isCash = cart.paymentMethod == PaymentMethod.cash;
    final tenderedValue =
        double.tryParse(_tenderedController.text.trim()) ?? estTotal;
    final estChange =
        isCash ? (tenderedValue - estTotal).clamp(0.0, double.infinity) : 0.0;

    return AlertDialog(
      title: const Text('Confirm Checkout'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Items: ${cart.totalUnits} · Payment: ${cart.paymentMethod.label}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Amount Due (Est.)',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      CurrencyFormatter.format(estTotal, store: store),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
              if (isCash) ...[
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _tenderedController,
                  enabled: !cart.checkoutOutcomeUncertain,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final baseErr = Validators.nonNegativeDecimal(
                      value,
                      label: 'Cash tendered',
                    );
                    if (baseErr != null) return baseErr;
                    final parsed = double.tryParse(value!.trim()) ?? 0;
                    if (parsed + 0.001 < estTotal) {
                      return 'Tendered cash must cover the total amount.';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(labelText: 'Cash Tendered'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Estimated Change',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      CurrencyFormatter.format(estChange, store: store),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: AppColors.success),
                    ),
                  ],
                ),
              ],
              if (cart.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  cart.errorMessage!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                cart.checkoutOutcomeUncertain
                    ? 'The previous result could not be confirmed. Retry this exact sale with the same request key before changing the cart.'
                    : 'Final totals and stock deductions must be verified atomically by the backend upon submission.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              cart.isSubmitting ? null : () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: cart.isSubmitting
              ? null
              : () async {
                  if (isCash && !(_formKey.currentState?.validate() ?? false)) {
                    return;
                  }
                  final tendered = isCash
                      ? (double.tryParse(_tenderedController.text.trim()) ??
                          estTotal)
                      : estTotal;

                  final result = await ref
                      .read(posControllerProvider.notifier)
                      .submitCheckout(amountTendered: tendered);
                  if (result != null && context.mounted) {
                    Navigator.of(context).pop(result);
                  }
                },
          child: cart.isSubmitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  cart.checkoutOutcomeUncertain
                      ? 'Retry Same Sale'
                      : 'Complete Sale',
                ),
        ),
      ],
    );
  }
}
