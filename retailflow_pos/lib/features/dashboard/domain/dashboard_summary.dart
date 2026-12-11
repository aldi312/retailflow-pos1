import 'package:equatable/equatable.dart';

import '../../inventory/domain/inventory_models.dart';
import '../../transactions/domain/transaction.dart';

class SalesTrendPoint extends Equatable {
  const SalesTrendPoint({required this.label, required this.amount});

  final String label;
  final double amount;

  factory SalesTrendPoint.fromJson(Map<String, dynamic> json) {
    return SalesTrendPoint(
      label: (json['label'] ?? '').toString(),
      amount: double.tryParse(
            (json['revenue'] ?? json['amount'] ?? 0).toString(),
          ) ??
          0.0,
    );
  }

  @override
  List<Object?> get props => [label, amount];
}

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.totalSales,
    required this.transactionCount,
    required this.totalProducts,
    required this.lowStockCount,
    required this.unitsSold,
    required this.salesTrend,
    required this.recentTransactions,
    required this.lowStockProducts,
    required this.recentStockMovements,
  });

  final double totalSales;
  final int transactionCount;
  final int totalProducts;
  final int lowStockCount;
  final int unitsSold;
  final List<SalesTrendPoint> salesTrend;
  final List<TransactionRecord> recentTransactions;
  final List<InventoryItem> lowStockProducts;
  final List<StockMovement> recentStockMovements;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rawTrend =
        (json['revenue_series'] ?? json['sales_trend']) as List<dynamic>? ??
            <dynamic>[];
    final rawTxns =
        json['recent_transactions'] as List<dynamic>? ?? <dynamic>[];
    final rawLowStock =
        json['low_stock_products'] as List<dynamic>? ?? <dynamic>[];
    final rawMovements =
        json['recent_stock_movements'] as List<dynamic>? ?? <dynamic>[];

    return DashboardSummary(
      totalSales: double.tryParse(
            (json['total_revenue'] ?? json['total_sales'] ?? 0).toString(),
          ) ??
          0.0,
      transactionCount: int.tryParse(
              (json['total_transactions'] ?? json['transaction_count'] ?? 0)
                  .toString()) ??
          0,
      totalProducts:
          int.tryParse((json['total_products'] ?? 0).toString()) ?? 0,
      lowStockCount:
          int.tryParse((json['low_stock_count'] ?? 0).toString()) ?? 0,
      unitsSold: int.tryParse((json['units_sold'] ?? 0).toString()) ?? 0,
      salesTrend: rawTrend
          .whereType<Map<String, dynamic>>()
          .map(SalesTrendPoint.fromJson)
          .toList(),
      recentTransactions: rawTxns
          .whereType<Map<String, dynamic>>()
          .map(TransactionRecord.fromJson)
          .toList(),
      lowStockProducts: rawLowStock
          .whereType<Map<String, dynamic>>()
          .map(InventoryItem.fromJson)
          .toList(),
      recentStockMovements: rawMovements
          .whereType<Map<String, dynamic>>()
          .map(StockMovement.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        totalSales,
        transactionCount,
        totalProducts,
        lowStockCount,
        unitsSold,
        salesTrend,
        recentTransactions,
        lowStockProducts,
        recentStockMovements,
      ];
}
