import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/reports_repository.dart';
import '../domain/sales_report.dart';

class DrfReportsRepository implements ReportsRepository {
  DrfReportsRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<SalesReportData> fetchSalesReport(
    ReportPeriod period, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final params = <String, dynamic>{'period': period.apiValue};
    if (period == ReportPeriod.custom) {
      if (startDate == null || endDate == null) {
        throw ArgumentError('Custom reports require a start and end date.');
      }
      params['start_date'] = _dateOnly(startDate);
      params['end_date'] = _dateOnly(endDate);
    }
    final summary = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.salesReports,
      queryParameters: params,
      parser: (data) => data as Map<String, dynamic>,
    );
    final start = DateTime.parse(summary['start_date'].toString());
    final end = DateTime.parse(summary['end_date'].toString());
    final transactions = await _apiClient.getPaginated<TransactionRecord>(
      ApiEndpoints.transactions,
      queryParameters: {
        'start_date': _dateOnly(start),
        'end_date': _dateOnly(end),
        'payment_status': PaymentStatus.paid.apiValue,
      },
      parser: TransactionRecord.fromJson,
    );
    return SalesReportData.fromJson(
      summary,
      period,
      transactions: transactions,
    );
  }

  String _dateOnly(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
