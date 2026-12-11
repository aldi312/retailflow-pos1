import '../../products/data/mock_product_repository.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../products/domain/product.dart';
import '../../transactions/data/mock_transaction_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository({
    required MockProductRepository productRepository,
    required MockTransactionRepository transactionRepository,
  })  : _productRepository = productRepository,
        _transactionRepository = transactionRepository;

  final MockProductRepository _productRepository;
  final MockTransactionRepository _transactionRepository;

  @override
  Future<DashboardSummary> fetchDashboardSummary({
    required bool includeSales,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final products = _productRepository.currentCatalog;
    final transactions = _transactionRepository.allRecords;

    final paidTxns = transactions
        .where((t) => t.paymentStatus == PaymentStatus.paid)
        .toList();

    final totalSales = paidTxns.fold<double>(
      1284.50,
      (sum, t) => sum + t.grandTotal,
    );

    return DashboardSummary(
      totalSales: includeSales ? totalSales : 0,
      transactionCount: includeSales ? 42 + paidTxns.length : 0,
      totalProducts:
          products.where((p) => p.status == ProductStatus.active).length,
      lowStockCount: products.where((p) => p.isLowStock).length,
      unitsSold: includeSales
          ? paidTxns.fold<int>(
              0,
              (sum, txn) =>
                  sum +
                  txn.items
                      .fold<int>(0, (itemSum, item) => itemSum + item.quantity),
            )
          : 0,
      salesTrend: includeSales
          ? const [
              SalesTrendPoint(label: 'Mon', amount: 185),
              SalesTrendPoint(label: 'Tue', amount: 240),
              SalesTrendPoint(label: 'Wed', amount: 198),
              SalesTrendPoint(label: 'Thu', amount: 312),
              SalesTrendPoint(label: 'Fri', amount: 420),
              SalesTrendPoint(label: 'Sat', amount: 510),
              SalesTrendPoint(label: 'Sun', amount: 345),
            ]
          : const [],
      recentTransactions:
          includeSales ? transactions.take(5).toList() : const [],
      lowStockProducts: products
          .where((p) => p.isLowStock)
          .map(
            (p) => InventoryItem(
              productId: p.id,
              productName: p.name,
              sku: p.sku,
              categoryName: p.categoryName,
              currentStock: p.stockQuantity,
              lowStockThreshold: p.lowStockThreshold,
            ),
          )
          .toList(),
      recentStockMovements: const [],
    );
  }
}
