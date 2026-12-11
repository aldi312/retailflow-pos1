import '../domain/reports_repository.dart';
import '../domain/sales_report.dart';

class MockReportsRepository implements ReportsRepository {
  @override
  Future<SalesReportData> fetchSalesReport(
    ReportPeriod period, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));

    switch (period) {
      case ReportPeriod.today:
        return const SalesReportData(
          period: ReportPeriod.today,
          totalRevenue: 486.40,
          totalTransactions: 18,
          averageOrderValue: 27.02,
          revenueSeries: [
            RevenuePoint(label: '09:00', revenue: 45),
            RevenuePoint(label: '11:00', revenue: 92),
            RevenuePoint(label: '13:00', revenue: 135),
            RevenuePoint(label: '15:00', revenue: 88),
            RevenuePoint(label: '17:00', revenue: 126.4),
          ],
          bestSellingProducts: _topProducts,
        );
      case ReportPeriod.last7Days:
        return const SalesReportData(
          period: ReportPeriod.last7Days,
          totalRevenue: 2410.75,
          totalTransactions: 84,
          averageOrderValue: 28.70,
          revenueSeries: [
            RevenuePoint(label: 'Mon', revenue: 210),
            RevenuePoint(label: 'Tue', revenue: 285),
            RevenuePoint(label: 'Wed', revenue: 260),
            RevenuePoint(label: 'Thu', revenue: 340),
            RevenuePoint(label: 'Fri', revenue: 460),
            RevenuePoint(label: 'Sat', revenue: 515),
            RevenuePoint(label: 'Sun', revenue: 340.75),
          ],
          bestSellingProducts: _topProducts,
        );
      case ReportPeriod.last30Days:
      case ReportPeriod.custom:
        return SalesReportData(
          period: period,
          totalRevenue: 9840.20,
          totalTransactions: 348,
          averageOrderValue: 28.28,
          revenueSeries: const [
            RevenuePoint(label: 'Wk 1', revenue: 2150),
            RevenuePoint(label: 'Wk 2', revenue: 2490),
            RevenuePoint(label: 'Wk 3', revenue: 2380),
            RevenuePoint(label: 'Wk 4', revenue: 2820.2),
          ],
          bestSellingProducts: _topProducts,
        );
    }
  }

  static const List<BestSellingProduct> _topProducts = [
    BestSellingProduct(
      productId: 'prod-101',
      productName: 'Artisan Arabica Coffee Beans (250g)',
      sku: 'BEV-001',
      unitsSold: 74,
      revenue: 1073.00,
    ),
    BestSellingProduct(
      productId: 'prod-401',
      productName: 'Essential Cotton Crewneck Tee (Navy, M)',
      sku: 'APP-001',
      unitsSold: 38,
      revenue: 759.62,
    ),
    BestSellingProduct(
      productId: 'prod-301',
      productName: 'Extra Virgin Olive Oil 500ml',
      sku: 'PAN-001',
      unitsSold: 29,
      revenue: 490.10,
    ),
    BestSellingProduct(
      productId: 'prod-201',
      productName: 'Butter Croissant',
      sku: 'BAK-001',
      unitsSold: 112,
      revenue: 392.00,
    ),
  ];
}
