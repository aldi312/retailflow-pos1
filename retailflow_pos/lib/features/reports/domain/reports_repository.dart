import 'sales_report.dart';

abstract class ReportsRepository {
  Future<SalesReportData> fetchSalesReport(
    ReportPeriod period, {
    DateTime? startDate,
    DateTime? endDate,
  });
}
