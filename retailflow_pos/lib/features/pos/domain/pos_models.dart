import 'package:equatable/equatable.dart';

import '../../products/domain/product.dart';
import '../../transactions/domain/transaction.dart';

enum DiscountType { fixed, percentage }

class CartItem extends Equatable {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  double get lineTotal => product.sellingPrice * quantity;

  CartItem copyWith({Product? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [product, quantity];
}

class CheckoutRequest {
  const CheckoutRequest({
    required this.idempotencyKey,
    required this.items,
    required this.discountAmount,
    required this.taxRatePercent,
    required this.paymentMethod,
    required this.amountTendered,
    required this.cashierName,
  });

  final String idempotencyKey;
  final List<CartItem> items;
  final double discountAmount;
  final double taxRatePercent;
  final PaymentMethod paymentMethod;
  final double amountTendered;
  final String cashierName;

  Map<String, dynamic> toPayload() => {
        'idempotency_key': idempotencyKey,
        'payment_method': paymentMethod.apiValue,
        'amount_tendered': amountTendered,
        'discount_amount': discountAmount,
        'items': items
            .map(
              (item) =>
                  {'product_id': item.product.id, 'quantity': item.quantity},
            )
            .toList(),
      };
}
