import 'package:equatable/equatable.dart';

enum PaymentMethod {
  cash('cash', 'Cash'),
  card('card', 'Card'),
  transfer('transfer', 'Bank Transfer'),
  ewallet('ewallet', 'E-Wallet');

  const PaymentMethod(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PaymentMethod fromApi(String? value) {
    return PaymentMethod.values.firstWhere(
      (m) => m.apiValue == value?.toLowerCase(),
      orElse: () => PaymentMethod.cash,
    );
  }
}

enum PaymentStatus {
  paid('paid', 'Paid'),
  pending('pending', 'Pending'),
  refunded('refunded', 'Refunded'),
  voided('voided', 'Voided');

  const PaymentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PaymentStatus fromApi(String? value) {
    return PaymentStatus.values.firstWhere(
      (s) => s.apiValue == value?.toLowerCase(),
      orElse: () => PaymentStatus.paid,
    );
  }
}

class TransactionLineItem extends Equatable {
  const TransactionLineItem({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  final String productId;
  final String productName;
  final String sku;
  final double unitPrice;
  final int quantity;
  final double lineTotal;

  factory TransactionLineItem.fromJson(Map<String, dynamic> json) {
    return TransactionLineItem(
      productId: (json['product_id'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      unitPrice: double.tryParse((json['unit_price'] ?? 0).toString()) ?? 0.0,
      quantity: int.tryParse((json['quantity'] ?? 0).toString()) ?? 0,
      lineTotal: double.tryParse((json['line_total'] ?? 0).toString()) ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [
        productId,
        productName,
        sku,
        unitPrice,
        quantity,
        lineTotal,
      ];
}

class TransactionRecord extends Equatable {
  const TransactionRecord({
    required this.id,
    required this.receiptNumber,
    required this.cashierName,
    required this.items,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.grandTotal,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.amountTendered,
    required this.changeDue,
    required this.createdAt,
    this.isDemoRecord = false,
  });

  final String id;
  final String receiptNumber;
  final String cashierName;
  final List<TransactionLineItem> items;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double grandTotal;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final double amountTendered;
  final double changeDue;
  final DateTime createdAt;
  final bool isDemoRecord;

  factory TransactionRecord.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? <dynamic>[];
    return TransactionRecord(
      id: (json['id'] ?? '').toString(),
      receiptNumber: (json['receipt_number'] ?? '').toString(),
      cashierName: (json['cashier_name'] ?? 'Staff').toString(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(TransactionLineItem.fromJson)
          .toList(),
      subtotal: double.tryParse((json['subtotal'] ?? 0).toString()) ?? 0.0,
      discountAmount:
          double.tryParse((json['discount_amount'] ?? 0).toString()) ?? 0.0,
      taxAmount: double.tryParse((json['tax_amount'] ?? 0).toString()) ?? 0.0,
      grandTotal: double.tryParse((json['grand_total'] ?? 0).toString()) ?? 0.0,
      paymentMethod: PaymentMethod.fromApi(json['payment_method'] as String?),
      paymentStatus: PaymentStatus.fromApi(json['payment_status'] as String?),
      amountTendered:
          double.tryParse((json['amount_tendered'] ?? 0).toString()) ?? 0.0,
      changeDue: double.tryParse((json['change_due'] ?? 0).toString()) ?? 0.0,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      isDemoRecord: false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        receiptNumber,
        cashierName,
        items,
        subtotal,
        discountAmount,
        taxAmount,
        grandTotal,
        paymentMethod,
        paymentStatus,
        amountTendered,
        changeDue,
        createdAt,
        isDemoRecord,
      ];
}
