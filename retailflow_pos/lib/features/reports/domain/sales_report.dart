import 'package:equatable/equatable.dart';

import '../../transactions/domain/transaction.dart';

enum ReportPeriod {
  today('today', 'Today'),
  last7Days('7d', '7 Days'),
  last30Days('30d', '30 Days'),
  custom('custom', 'Custom');

  const ReportPeriod(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class RevenuePoint extends Equatable {
  const RevenuePoint({required this.label, required this.revenue});

  final String label;
  final double revenue;

  factory RevenuePoint.fromJson(Map<String, dynamic> json) {
    return RevenuePoint(
      label: (json['label'] ?? '').toString(),
      revenue: double.tryParse((json['revenue'] ?? 0).toString()) ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [label, revenue];
}

class BestSellingProduct extends Equatable {
  const BestSellingProduct({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.unitsSold,
    required this.revenue,
  });

  final String productId;
  final String productName;
  final String sku;
  final int unitsSold;
  final double revenue;

  factory BestSellingProduct.fromJson(Map<String, dynamic> json) {
    return BestSellingProduct(
      productId: (json['product_id'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      unitsSold: int.tryParse((json['units_sold'] ?? 0).toString()) ?? 0,
      revenue: double.tryParse((json['revenue'] ?? 0).toString()) ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [productId, productName, sku, unitsSold, revenue];
}

class SalesReportData extends Equatable {
  const SalesReportData({
    required this.period,
    required this.totalRevenue,
    required this.totalTransactions,
    required this.averageOrderValue,
    required this.revenueSeries,
    required this.bestSellingProducts,
    this.unitsSold = 0,
    this.startDate,
    this.endDate,
    this.transactions = const [],
  });

  final ReportPeriod period;
  final double totalRevenue;
  final int totalTransactions;
  final double averageOrderValue;
  final List<RevenuePoint> revenueSeries;
  final List<BestSellingProduct> bestSellingProducts;
  final int unitsSold;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<TransactionRecord> transactions;

  factory SalesReportData.fromJson(
    Map<String, dynamic> json,
    ReportPeriod period, {
    List<TransactionRecord> transactions = const [],
  }) {
    final rawSeries = json['revenue_series'] as List<dynamic>? ?? <dynamic>[];
    final rawTop =
        json['best_selling_products'] as List<dynamic>? ?? <dynamic>[];

    return SalesReportData(
      period: period,
      totalRevenue:
          double.tryParse((json['total_revenue'] ?? 0).toString()) ?? 0.0,
      totalTransactions:
          int.tryParse((json['total_transactions'] ?? 0).toString()) ?? 0,
      averageOrderValue:
          double.tryParse((json['average_order_value'] ?? 0).toString()) ?? 0.0,
      revenueSeries: rawSeries
          .whereType<Map<String, dynamic>>()
          .map(RevenuePoint.fromJson)
          .toList(),
      bestSellingProducts: rawTop
          .whereType<Map<String, dynamic>>()
          .map(BestSellingProduct.fromJson)
          .toList(),
      unitsSold: int.tryParse((json['units_sold'] ?? 0).toString()) ?? 0,
      startDate: DateTime.tryParse((json['start_date'] ?? '').toString()),
      endDate: DateTime.tryParse((json['end_date'] ?? '').toString()),
      transactions: transactions,
    );
  }

  @override
  List<Object?> get props => [
        period,
        totalRevenue,
        totalTransactions,
        averageOrderValue,
        revenueSeries,
        bestSellingProducts,
        unitsSold,
        startDate,
        endDate,
        transactions,
      ];
}
