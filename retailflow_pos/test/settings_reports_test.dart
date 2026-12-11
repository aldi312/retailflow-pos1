import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retailflow_pos/app/config/app_config.dart';
import 'package:retailflow_pos/core/network/api_client.dart';
import 'package:retailflow_pos/core/network/token_storage.dart';
import 'package:retailflow_pos/features/reports/data/drf_reports_repository.dart';
import 'package:retailflow_pos/features/reports/domain/reports_repository.dart';
import 'package:retailflow_pos/features/reports/domain/sales_report.dart';
import 'package:retailflow_pos/features/reports/presentation/reports_screen.dart';
import 'package:retailflow_pos/features/settings/data/drf_settings_repository.dart';
import 'package:retailflow_pos/features/settings/domain/settings_repository.dart';
import 'package:retailflow_pos/features/settings/domain/store_settings.dart';
import 'package:retailflow_pos/features/settings/presentation/settings_screen.dart';
import 'package:retailflow_pos/shared/models/store_context.dart';
import 'package:retailflow_pos/shared/providers/core_providers.dart';
import 'package:retailflow_pos/shared/providers/repository_providers.dart';

void main() {
  testWidgets('API Settings page shows stored fields and saves supported data',
      (tester) async {
    final repository = _FakeSettingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_apiConfig),
          activeStoreIdProvider.overrideWithValue('store-a'),
          settingsRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Store Profile'), findsOneWidget);
    expect(find.text('Tax Configuration'), findsOneWidget);
    expect(find.text('Currency & Tax Configuration'), findsNothing);
    await tester.ensureVisible(find.text('Save Settings'));
    await tester.tap(find.text('Save Settings'));
    await tester.pumpAndSettle();
    expect(repository.saved?.storeName, 'Test Store');
  });

  testWidgets('Reports page renders live report values and empty history state',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeStoreIdProvider.overrideWithValue('store-a'),
          storeContextProvider.overrideWithValue(const StoreContext(
            storeId: 'store-a',
            storeName: 'Test Store',
            currencyCode: 'IDR',
            currencySymbol: 'Rp',
            decimalDigits: 0,
            taxRatePercent: 0,
            localeCode: 'id_ID',
          )),
          reportsRepositoryProvider.overrideWithValue(_FakeReportsRepository()),
        ],
        child: const MaterialApp(home: Scaffold(body: ReportsScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Transactions'), findsOneWidget);
    expect(find.text('Products Sold'), findsOneWidget);
    expect(find.text('No paid transactions for this period.'), findsOneWidget);
  });

  test('Settings API contract reads and patches only supported Store fields',
      () async {
    final adapter = _QueueAdapter((request, _) {
      if (request.method == 'GET') {
        expect(request.path, '/api/v1/settings/');
        return _jsonResponse(_settingsJson);
      }
      expect(request.method, 'PATCH');
      expect(request.path, '/api/v1/settings/');
      expect(request.data, {
        'store_name': 'Test Store',
        'address': '',
        'phone': '',
        'email': '',
        'tax_rate_percent': '0.00',
      });
      return _jsonResponse(_settingsJson);
    });
    final repository = DrfSettingsRepository(apiClient: _client(adapter));

    final initial = await repository.fetchSettings();
    final saved = await repository.updateSettings(initial);

    expect(saved.storeName, 'Test Store');
    expect(adapter.requests, hasLength(2));
  });

  test('Reports API contract uses summary plus paid tenant-scoped history',
      () async {
    final adapter = _QueueAdapter((request, _) {
      if (request.path == '/api/v1/reports/sales/') {
        expect(request.queryParameters['period'], '7d');
        return _jsonResponse({
          'period': '7d',
          'start_date': '2026-12-04',
          'end_date': '2026-12-10',
          'total_revenue': '15000.00',
          'total_transactions': 1,
          'average_order_value': '15000.00',
          'units_sold': 1,
          'revenue_series': [
            {'date': '2026-12-10', 'label': '10/12', 'revenue': '15000.00'},
          ],
          'best_selling_products': [],
        });
      }
      expect(request.path, '/api/v1/transactions/');
      expect(request.queryParameters['payment_status'], 'paid');
      expect(request.queryParameters['start_date'], '2026-12-04');
      return _jsonResponse({'count': 0, 'next': null, 'results': []});
    });

    final report = await DrfReportsRepository(apiClient: _client(adapter))
        .fetchSalesReport(ReportPeriod.last7Days);

    expect(report.totalRevenue, 15000);
    expect(report.unitsSold, 1);
    expect(report.transactions, isEmpty);
    expect(adapter.requests, hasLength(2));
  });
}

const _apiConfig = AppConfig(
  apiBaseUrl: 'http://127.0.0.1:8000',
  useMockData: false,
  environmentName: 'test',
);

const _settingsJson = {
  'store_id': 'store-a',
  'store_name': 'Test Store',
  'address': '',
  'phone': '',
  'email': '',
  'tax_rate_percent': '0.00',
};

class _FakeSettingsRepository implements SettingsRepository {
  StoreSettings? saved;

  @override
  Future<StoreSettings> fetchSettings() async =>
      StoreSettings.fromJson(_settingsJson);

  @override
  Future<StoreSettings> updateSettings(StoreSettings settings) async {
    saved = settings;
    return settings;
  }
}

class _FakeReportsRepository implements ReportsRepository {
  @override
  Future<SalesReportData> fetchSalesReport(
    ReportPeriod period, {
    DateTime? startDate,
    DateTime? endDate,
  }) async =>
      SalesReportData.fromJson({
        'total_revenue': '0.00',
        'total_transactions': 0,
        'average_order_value': '0.00',
        'units_sold': 0,
        'revenue_series': [],
        'best_selling_products': [],
      }, period);
}

ApiClient _client(HttpClientAdapter adapter) => ApiClient(
      config: _apiConfig,
      tokenStorage: InMemoryTokenStorage(),
      onSessionExpired: () {},
      httpClientAdapter: adapter,
    );

ResponseBody _jsonResponse(Object body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this.respond);

  final ResponseBody Function(RequestOptions request, int index) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final index = requests.length;
    requests.add(options);
    return respond(options, index);
  }

  @override
  void close({bool force = false}) {}
}
