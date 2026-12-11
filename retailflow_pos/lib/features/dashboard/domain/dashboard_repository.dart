import 'dashboard_summary.dart';

abstract class DashboardRepository {
  Future<DashboardSummary> fetchDashboardSummary({required bool includeSales});
}
