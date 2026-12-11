import '../../../core/errors/app_failure.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

class MockTransactionRepository implements TransactionRepository {
  final List<TransactionRecord> _records = [
    TransactionRecord(
      id: 'txn-1003',
      receiptNumber: 'RF-2026-1003',
      cashierName: 'Marcus Chen',
      items: const [
        TransactionLineItem(
          productId: 'prod-101',
          productName: 'Artisan Arabica Coffee Beans (250g)',
          sku: 'BEV-001',
          unitPrice: 14.50,
          quantity: 2,
          lineTotal: 29.00,
        ),
        TransactionLineItem(
          productId: 'prod-201',
          productName: 'Butter Croissant',
          sku: 'BAK-001',
          unitPrice: 3.50,
          quantity: 2,
          lineTotal: 7.00,
        ),
      ],
      subtotal: 36.00,
      discountAmount: 0.00,
      taxAmount: 3.06,
      grandTotal: 39.06,
      paymentMethod: PaymentMethod.card,
      paymentStatus: PaymentStatus.paid,
      amountTendered: 39.06,
      changeDue: 0.00,
      createdAt: DateTime.now().subtract(const Duration(minutes: 42)),
      isDemoRecord: true,
    ),
    TransactionRecord(
      id: 'txn-1002',
      receiptNumber: 'RF-2026-1002',
      cashierName: 'Marcus Chen',
      items: const [
        TransactionLineItem(
          productId: 'prod-401',
          productName: 'Essential Cotton Crewneck Tee (Navy, M)',
          sku: 'APP-001',
          unitPrice: 19.99,
          quantity: 1,
          lineTotal: 19.99,
        ),
        TransactionLineItem(
          productId: 'prod-402',
          productName: 'Heavyweight Canvas Market Tote',
          sku: 'APP-002',
          unitPrice: 12.00,
          quantity: 1,
          lineTotal: 12.00,
        ),
      ],
      subtotal: 31.99,
      discountAmount: 2.00,
      taxAmount: 2.55,
      grandTotal: 32.54,
      paymentMethod: PaymentMethod.cash,
      paymentStatus: PaymentStatus.paid,
      amountTendered: 40.00,
      changeDue: 7.46,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      isDemoRecord: true,
    ),
    TransactionRecord(
      id: 'txn-1001',
      receiptNumber: 'RF-2026-1001',
      cashierName: 'Elena Vance',
      items: const [
        TransactionLineItem(
          productId: 'prod-301',
          productName: 'Extra Virgin Olive Oil 500ml',
          sku: 'PAN-001',
          unitPrice: 16.90,
          quantity: 1,
          lineTotal: 16.90,
        ),
      ],
      subtotal: 16.90,
      discountAmount: 0.00,
      taxAmount: 1.44,
      grandTotal: 18.34,
      paymentMethod: PaymentMethod.ewallet,
      paymentStatus: PaymentStatus.refunded,
      amountTendered: 18.34,
      changeDue: 0.00,
      createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      isDemoRecord: true,
    ),
  ];

  List<TransactionRecord> get allRecords => List.unmodifiable(_records);

  void recordDemoTransaction(TransactionRecord record) {
    _records.insert(0, record);
  }

  @override
  Future<List<TransactionRecord>> fetchTransactions({
    DateTime? startDate,
    DateTime? endDate,
    PaymentStatus? status,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return _records.where((txn) {
      final afterStart = startDate == null ||
          !txn.createdAt.isBefore(
            DateTime(startDate.year, startDate.month, startDate.day),
          );
      final beforeEnd = endDate == null ||
          !txn.createdAt.isAfter(
            DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59),
          );
      final matchesStatus = status == null || txn.paymentStatus == status;
      return afterStart && beforeEnd && matchesStatus;
    }).toList();
  }

  @override
  Future<TransactionRecord> fetchTransactionById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final found = _records.cast<TransactionRecord?>().firstWhere(
          (t) => t!.id == id,
          orElse: () => null,
        );
    if (found == null) throw const NotFoundFailure('Transaction not found.');
    return found;
  }
}
