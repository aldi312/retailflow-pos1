import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/dashboard_repository.dart';
import '../domain/dashboard_summary.dart';

class DrfDashboardRepository implements DashboardRepository {
  DrfDashboardRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<DashboardSummary> fetchDashboardSummary({
    required bool includeSales,
  }) async {
    final results = await Future.wait([
      _fetchMap(
        ApiEndpoints.products,
        queryParameters: const {'is_active': true},
      ),
      _fetchMap(
        ApiEndpoints.inventory,
        queryParameters: const {'low_stock_only': true},
      ),
      _fetchRecent<StockMovement>(
        ApiEndpoints.inventoryMovements,
        StockMovement.fromJson,
      ),
      if (includeSales) ...[
        _fetchMap(
          ApiEndpoints.salesReports,
          queryParameters: const {'period': 'today'},
        ),
        _fetchMap(
          ApiEndpoints.salesReports,
          queryParameters: const {'period': '7d'},
        ),
        _fetchRecent<TransactionRecord>(
          ApiEndpoints.transactions,
          TransactionRecord.fromJson,
        ),
      ],
    ]);

    final productsPage = results[0] as Map<String, dynamic>;
    final lowStockPage = results[1] as Map<String, dynamic>;
    final movements = results[2] as List<StockMovement>;
    final today = includeSales ? results[3] as Map<String, dynamic> : null;
    final week = includeSales ? results[4] as Map<String, dynamic> : null;
    final transactionsPage = includeSales
        ? results[5] as List<TransactionRecord>
        : const <TransactionRecord>[];
    final rawSeries = week?['revenue_series'] as List<dynamic>? ?? <dynamic>[];

    return DashboardSummary(
      totalSales: _number(today?['total_revenue']),
      transactionCount: _integer(today?['total_transactions']),
      totalProducts: _integer(productsPage['count']),
      lowStockCount: _integer(lowStockPage['count']),
      unitsSold: _integer(today?['units_sold']),
      salesTrend: rawSeries
          .whereType<Map<String, dynamic>>()
          .map(SalesTrendPoint.fromJson)
          .toList(),
      recentTransactions: transactionsPage.take(5).toList(),
      lowStockProducts: _pageResults(lowStockPage)
          .take(5)
          .map(InventoryItem.fromJson)
          .toList(),
      recentStockMovements: movements.take(5).toList(),
    );
  }

  Future<Map<String, dynamic>> _fetchMap(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    return _apiClient.get<Map<String, dynamic>>(
      path,
      queryParameters: queryParameters,
      parser: (data) => data as Map<String, dynamic>,
    );
  }

  Future<List<T>> _fetchRecent<T>(
    String path,
    T Function(Map<String, dynamic>) parser,
  ) async {
    final page = await _fetchMap(path, queryParameters: const {'page': 1});
    return _pageResults(page).map(parser).toList();
  }

  List<Map<String, dynamic>> _pageResults(Map<String, dynamic> page) {
    final rows = page['results'];
    return rows is List<dynamic>
        ? rows.whereType<Map<String, dynamic>>().toList()
        : const [];
  }

  double _number(dynamic value) =>
      double.tryParse((value ?? 0).toString()) ?? 0;

  int _integer(dynamic value) => int.tryParse((value ?? 0).toString()) ?? 0;
}
