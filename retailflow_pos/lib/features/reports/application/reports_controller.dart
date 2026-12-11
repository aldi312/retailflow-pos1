import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/sales_report.dart';

class ReportsController extends AsyncNotifier<SalesReportData> {
  ReportPeriod _period = ReportPeriod.last7Days;
  DateTime? _startDate;
  DateTime? _endDate;

  ReportPeriod get currentPeriod => _period;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;

  @override
  Future<SalesReportData> build() {
    ref.watch(activeStoreIdProvider);
    return ref.read(reportsRepositoryProvider).fetchSalesReport(_period);
  }

  Future<void> changePeriod(ReportPeriod period) async {
    _period = period;
    _startDate = null;
    _endDate = null;
    if (period == ReportPeriod.custom) return;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(reportsRepositoryProvider).fetchSalesReport(period),
    );
  }

  Future<void> setCustomRange(DateTime start, DateTime end) async {
    _period = ReportPeriod.custom;
    _startDate = DateTime(start.year, start.month, start.day);
    _endDate = DateTime(end.year, end.month, end.day);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(reportsRepositoryProvider).fetchSalesReport(
            _period,
            startDate: _startDate,
            endDate: _endDate,
          ),
    );
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(reportsRepositoryProvider).fetchSalesReport(
            _period,
            startDate: _startDate,
            endDate: _endDate,
          ),
    );
  }
}

final reportsControllerProvider =
    AsyncNotifierProvider<ReportsController, SalesReportData>(
  ReportsController.new,
);
