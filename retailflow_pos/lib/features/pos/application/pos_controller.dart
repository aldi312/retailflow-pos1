import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../shared/providers/core_providers.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../auth/application/auth_controller.dart';
import '../../inventory/application/inventory_controller.dart';
import '../../products/application/product_controller.dart';
import '../../products/domain/product.dart';
import '../../transactions/application/transaction_controller.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/pos_models.dart';

class PosCartState extends Equatable {
  const PosCartState({
    this.items = const [],
    this.discountType = DiscountType.fixed,
    this.discountValue = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.isSubmitting = false,
    this.checkoutOutcomeUncertain = false,
    this.errorMessage,
    this.lastTransaction,
  });

  final List<CartItem> items;
  final DiscountType discountType;
  final double discountValue;
  final PaymentMethod paymentMethod;
  final bool isSubmitting;
  final bool checkoutOutcomeUncertain;
  final String? errorMessage;
  final TransactionRecord? lastTransaction;

  int get totalUnits => items.fold<int>(0, (sum, item) => sum + item.quantity);

  /// Presentation estimate only; backend DRF remains authoritative.
  double get subtotal =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  double get discountAmount {
    if (discountValue <= 0 || subtotal <= 0) return 0;
    if (discountType == DiscountType.percentage) {
      final pct = discountValue.clamp(0.0, 100.0);
      return subtotal * (pct / 100.0);
    }
    return discountValue.clamp(0.0, subtotal);
  }

  double estimatedTax(double taxRatePercent) {
    final taxable = (subtotal - discountAmount).clamp(0.0, double.infinity);
    return taxable * (taxRatePercent / 100.0);
  }

  double estimatedGrandTotal(double taxRatePercent) {
    final taxable = (subtotal - discountAmount).clamp(0.0, double.infinity);
    return taxable + estimatedTax(taxRatePercent);
  }

  PosCartState copyWith({
    List<CartItem>? items,
    DiscountType? discountType,
    double? discountValue,
    PaymentMethod? paymentMethod,
    bool? isSubmitting,
    bool? checkoutOutcomeUncertain,
    String? errorMessage,
    bool clearError = false,
    TransactionRecord? lastTransaction,
    bool clearLastTransaction = false,
  }) {
    return PosCartState(
      items: items ?? this.items,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      checkoutOutcomeUncertain:
          checkoutOutcomeUncertain ?? this.checkoutOutcomeUncertain,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastTransaction: clearLastTransaction
          ? null
          : (lastTransaction ?? this.lastTransaction),
    );
  }

  @override
  List<Object?> get props => [
        items,
        discountType,
        discountValue,
        paymentMethod,
        isSubmitting,
        checkoutOutcomeUncertain,
        errorMessage,
        lastTransaction,
      ];
}

class PosController extends Notifier<PosCartState> {
  static const _uuid = Uuid();
  String? _pendingIdempotencyKey;
  CheckoutRequest? _pendingCheckoutRequest;

  double? get pendingAmountTendered => _pendingCheckoutRequest?.amountTendered;

  @override
  PosCartState build() => const PosCartState();

  bool _canEditCart() {
    if (state.isSubmitting) return false;
    if (!state.checkoutOutcomeUncertain) return true;
    state = state.copyWith(
      errorMessage:
          'The previous checkout result is unknown. Retry the same sale before editing the cart.',
    );
    return false;
  }

  void addProduct(Product product) {
    if (!_canEditCart()) return;
    if (product.status != ProductStatus.active) {
      state = state.copyWith(errorMessage: '"${product.name}" is inactive.');
      return;
    }
    if (product.isOutOfStock) {
      state = state.copyWith(
        errorMessage: '"${product.name}" is out of stock.',
      );
      return;
    }

    final existingIdx = state.items.indexWhere(
      (item) => item.product.id == product.id,
    );
    final updated = List<CartItem>.from(state.items);

    if (existingIdx >= 0) {
      final existing = updated[existingIdx];
      if (existing.quantity >= product.stockQuantity) {
        state = state.copyWith(
          errorMessage:
              'Maximum available stock (${product.stockQuantity}) reached for "${product.name}".',
        );
        return;
      }
      updated[existingIdx] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      updated.add(CartItem(product: product, quantity: 1));
    }

    _pendingIdempotencyKey = null;
    state = state.copyWith(items: updated, clearError: true);
  }

  void updateQuantity(String productId, int quantity) {
    if (!_canEditCart()) return;
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }

    final index =
        state.items.indexWhere((item) => item.product.id == productId);
    if (index < 0) return;
    final item = state.items[index];
    if (item.product.stockQuantity <= 0 ||
        quantity > item.product.stockQuantity) {
      state = state.copyWith(
        errorMessage:
            'Only ${item.product.stockQuantity} units of "${item.product.name}" are available.',
      );
      return;
    }
    final updated = List<CartItem>.from(state.items);
    updated[index] = item.copyWith(quantity: quantity);

    _pendingIdempotencyKey = null;
    state = state.copyWith(items: updated, clearError: true);
  }

  void removeItem(String productId) {
    if (!_canEditCart()) return;
    final updated =
        state.items.where((item) => item.product.id != productId).toList();
    _pendingIdempotencyKey = null;
    state = state.copyWith(items: updated, clearError: true);
  }

  void setDiscount({required DiscountType type, required double value}) {
    if (!_canEditCart()) return;
    if (!value.isFinite) {
      state = state.copyWith(errorMessage: 'Discount must be a valid number.');
      return;
    }
    _pendingIdempotencyKey = null;
    state = state.copyWith(
      discountType: type,
      discountValue: value < 0 ? 0 : value,
      clearError: true,
    );
  }

  void setPaymentMethod(PaymentMethod method) {
    if (!_canEditCart()) return;
    if (method != state.paymentMethod) _pendingIdempotencyKey = null;
    state = state.copyWith(paymentMethod: method, clearError: true);
  }

  void clearCart() {
    if (!_canEditCart()) return;
    _pendingIdempotencyKey = null;
    state = const PosCartState();
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<TransactionRecord?> submitCheckout({
    required double amountTendered,
  }) async {
    if (state.isSubmitting || state.items.isEmpty) return null;

    final pendingRequest = _pendingCheckoutRequest;
    if (pendingRequest == null) {
      final store = ref.read(storeContextProvider);
      final estimatedTotal = state.estimatedGrandTotal(store.taxRatePercent);
      if (!amountTendered.isFinite || amountTendered < 0) {
        state = state.copyWith(errorMessage: 'Tendered amount must be valid.');
        return null;
      }
      if (state.paymentMethod == PaymentMethod.cash &&
          amountTendered + 0.001 < estimatedTotal) {
        state = state.copyWith(
          errorMessage: 'Cash tendered must cover the estimated total.',
        );
        return null;
      }
      if (state.items.any((item) =>
          item.quantity <= 0 || item.quantity > item.product.stockQuantity)) {
        state = state.copyWith(
          errorMessage: 'Review item quantities against available stock.',
        );
        return null;
      }

      _pendingIdempotencyKey ??= _uuid.v4();
      final user = ref.read(authControllerProvider).user;
      _pendingCheckoutRequest = CheckoutRequest(
        idempotencyKey: _pendingIdempotencyKey!,
        items: List<CartItem>.unmodifiable(state.items),
        discountAmount: state.discountAmount,
        taxRatePercent: store.taxRatePercent,
        paymentMethod: state.paymentMethod,
        amountTendered: amountTendered,
        cashierName: user?.fullName ?? 'Cashier',
      );
    }
    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final result = await ref.read(posRepositoryProvider).submitTransaction(
            _pendingCheckoutRequest!,
          );

      _pendingIdempotencyKey = null;
      _pendingCheckoutRequest = null;
      state = PosCartState(lastTransaction: result);

      // Refresh product stock, inventory, and transactions lists
      ref.invalidate(productListControllerProvider);
      ref.invalidate(inventoryControllerProvider);
      ref.invalidate(transactionListControllerProvider);

      return result;
    } catch (error) {
      final failure = ErrorMapper.mapException(error);
      final outcomeUncertain = failure is NetworkFailure ||
          failure is ServerFailure ||
          failure is UnknownFailure;
      if (!outcomeUncertain) {
        _pendingIdempotencyKey = null;
        _pendingCheckoutRequest = null;
      }
      state = state.copyWith(
        isSubmitting: false,
        checkoutOutcomeUncertain: outcomeUncertain,
        errorMessage: failure.message,
      );
      return null;
    }
  }
}

final posControllerProvider = NotifierProvider<PosController, PosCartState>(
  PosController.new,
);
