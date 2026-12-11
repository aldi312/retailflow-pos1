import 'dart:async';
import 'dart:convert';

import '../../../core/errors/app_failure.dart';
import '../../products/data/mock_product_repository.dart';
import '../../products/domain/product.dart';
import '../../transactions/data/mock_transaction_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/pos_models.dart';
import '../domain/pos_repository.dart';

class MockPosRepository implements PosRepository {
  MockPosRepository({
    required MockProductRepository productRepository,
    required MockTransactionRepository transactionRepository,
  })  : _productRepository = productRepository,
        _transactionRepository = transactionRepository;

  final MockProductRepository _productRepository;
  final MockTransactionRepository _transactionRepository;
  final Map<String, TransactionRecord> _processedKeys = {};
  final Map<String, String> _processedRequestFingerprints = {};
  Future<void> _transactionQueue = Future<void>.value();

  @override
  Future<TransactionRecord> submitTransaction(CheckoutRequest request) {
    return _runSerialized(() => _submitTransaction(request));
  }

  Future<T> _runSerialized<T>(Future<T> Function() action) async {
    final previous = _transactionQueue;
    final release = Completer<void>();
    _transactionQueue = release.future;
    await previous;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }

  Future<TransactionRecord> _submitTransaction(CheckoutRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    // Idempotency guard simulating backend duplicate prevention
    final existing = _processedKeys[request.idempotencyKey];
    if (existing != null) {
      if (_processedRequestFingerprints[request.idempotencyKey] !=
          jsonEncode(request.toPayload())) {
        throw const ConflictFailure(
          'Idempotency key was already used for a different checkout request.',
        );
      }
      return existing;
    }

    if (request.items.isEmpty) {
      throw const ValidationFailure('Cart cannot be empty.');
    }
    if (request.items.any((item) => item.quantity <= 0)) {
      throw const ValidationFailure('Item quantities must be greater than 0.');
    }
    if (request.items.map((item) => item.product.id).toSet().length !=
        request.items.length) {
      throw const ValidationFailure(
          'A product can only appear once in the cart.');
    }
    if (!request.discountAmount.isFinite || request.discountAmount < 0) {
      throw const ValidationFailure(
          'Discount must be a valid non-negative amount.');
    }
    if (!request.taxRatePercent.isFinite || request.taxRatePercent < 0) {
      throw const ValidationFailure(
          'Tax rate must be a valid non-negative amount.');
    }
    if (!request.amountTendered.isFinite || request.amountTendered < 0) {
      throw const ValidationFailure(
          'Tendered amount must be valid and non-negative.');
    }

    // Re-read the canonical mock catalog while holding the transaction queue.
    final products = <String, Product>{};
    for (final item in request.items) {
      final current = await _productRepository.fetchProductById(
        item.product.id,
      );
      if (current.status != ProductStatus.active) {
        throw ValidationFailure('"${current.name}" is not available for sale.');
      }
      if (current.stockQuantity < item.quantity) {
        throw ConflictFailure(
          'Insufficient stock for "${current.name}". Available: ${current.stockQuantity}.',
        );
      }
      products[current.id] = current;
    }

    double subtotal = 0;
    final lineItems = <TransactionLineItem>[];
    for (final item in request.items) {
      final product = products[item.product.id]!;
      final lineTotal = product.sellingPrice * item.quantity;
      subtotal += lineTotal;
      lineItems.add(
        TransactionLineItem(
          productId: product.id,
          productName: product.name,
          sku: product.sku,
          unitPrice: product.sellingPrice,
          quantity: item.quantity,
          lineTotal: lineTotal,
        ),
      );
    }

    final discount = request.discountAmount.clamp(0.0, subtotal);
    final taxable = (subtotal - discount).clamp(0.0, double.infinity);
    final taxAmount = taxable * (request.taxRatePercent / 100.0);
    final grandTotal = taxable + taxAmount;
    final tendered = request.paymentMethod == PaymentMethod.cash
        ? request.amountTendered
        : grandTotal;

    if (request.paymentMethod == PaymentMethod.cash && tendered < grandTotal) {
      throw const ValidationFailure(
        'Cash tendered is less than the grand total.',
      );
    }

    // Apply stock only after every validation succeeds.
    for (final item in request.items) {
      _productRepository.adjustStockLocally(item.product.id, -item.quantity);
    }

    final now = DateTime.now();
    final record = TransactionRecord(
      id: 'txn-${now.millisecondsSinceEpoch}',
      receiptNumber:
          'DEMO-${now.millisecondsSinceEpoch.toString().substring(7)}',
      cashierName: request.cashierName,
      items: lineItems,
      subtotal: subtotal,
      discountAmount: discount,
      taxAmount: taxAmount,
      grandTotal: grandTotal,
      paymentMethod: request.paymentMethod,
      paymentStatus: PaymentStatus.paid,
      amountTendered: tendered,
      changeDue: (tendered - grandTotal).clamp(0.0, double.infinity),
      createdAt: now,
      isDemoRecord: true,
    );

    _processedKeys[request.idempotencyKey] = record;
    _processedRequestFingerprints[request.idempotencyKey] =
        jsonEncode(request.toPayload());
    _transactionRepository.recordDemoTransaction(record);
    return record;
  }
}
