import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retailflow_pos/app/config/app_config.dart';
import 'package:retailflow_pos/core/network/api_client.dart';
import 'package:retailflow_pos/core/network/token_storage.dart';
import 'package:retailflow_pos/features/dashboard/data/drf_dashboard_repository.dart';

void main() {
  test('Dashboard combines active-store endpoints and today/weekly reports',
      () async {
    final adapter = _RecordingAdapter((request) {
      switch (request.path) {
        case '/api/v1/products/':
          expect(request.queryParameters['is_active'], true);
          return _json({
            'count': 3,
            'results': [],
            'next': null,
          });
        case '/api/v1/inventory/':
          expect(request.queryParameters['low_stock_only'], true);
          return _json({
            'count': 1,
            'next': null,
            'results': [_lowStockItem],
          });
        case '/api/v1/inventory/movements/':
          return _json({
            'count': 1,
            'next': null,
            'results': [_saleMovement],
          });
        case '/api/v1/reports/sales/':
          final period = request.queryParameters['period'];
          if (period == 'today') {
            return _json({
              'total_revenue': '15000.00',
              'total_transactions': 1,
              'units_sold': 1,
              'revenue_series': [
                {'date': '2026-12-10', 'label': '10/12', 'revenue': '15000.00'},
              ],
            });
          }
          expect(period, '7d');
          return _json({
            'revenue_series': [
              {'date': '2026-12-04', 'label': '04/12', 'revenue': '0.00'},
              {'date': '2026-12-05', 'label': '05/12', 'revenue': '0.00'},
              {'date': '2026-12-06', 'label': '06/12', 'revenue': '0.00'},
              {'date': '2026-12-07', 'label': '07/12', 'revenue': '0.00'},
              {'date': '2026-12-08', 'label': '08/12', 'revenue': '0.00'},
              {'date': '2026-12-09', 'label': '09/12', 'revenue': '0.00'},
              {'date': '2026-12-10', 'label': '10/12', 'revenue': '15000.00'},
            ],
          });
        case '/api/v1/transactions/':
          return _json({
            'count': 1,
            'next': null,
            'results': [_transaction],
          });
        default:
          throw StateError('Unexpected dashboard request ${request.path}');
      }
    });

    final summary = await DrfDashboardRepository(
      apiClient: _apiClient(adapter),
    ).fetchDashboardSummary(includeSales: true);

    expect(summary.totalSales, 15000);
    expect(summary.transactionCount, 1);
    expect(summary.unitsSold, 1);
    expect(summary.totalProducts, 3);
    expect(summary.lowStockCount, 1);
    expect(summary.lowStockProducts.single.productName, 'Pisang');
    expect(summary.salesTrend, hasLength(7));
    expect(summary.recentTransactions.single.receiptNumber, 'RF-2026-0001');
    expect(summary.recentStockMovements.single.resultingStock, 9);
    expect(adapter.requests, hasLength(6));
  });

  test('Inventory Staff dashboard skips sales and transaction endpoints',
      () async {
    final adapter = _RecordingAdapter((request) {
      switch (request.path) {
        case '/api/v1/products/':
          return _json({'count': 2, 'results': [], 'next': null});
        case '/api/v1/inventory/':
          return _json({'count': 0, 'results': [], 'next': null});
        case '/api/v1/inventory/movements/':
          return _json({'count': 0, 'results': [], 'next': null});
        default:
          throw StateError('Unauthorized endpoint requested: ${request.path}');
      }
    });

    final summary = await DrfDashboardRepository(
      apiClient: _apiClient(adapter),
    ).fetchDashboardSummary(includeSales: false);

    expect(summary.totalProducts, 2);
    expect(summary.totalSales, 0);
    expect(summary.transactionCount, 0);
    expect(summary.unitsSold, 0);
    expect(summary.salesTrend, isEmpty);
    expect(summary.recentTransactions, isEmpty);
    expect(adapter.requests, hasLength(3));
  });
}

const _config = AppConfig(
  apiBaseUrl: 'http://127.0.0.1:8000',
  useMockData: false,
  environmentName: 'test',
);

const _lowStockItem = {
  'product_id': 'product-1',
  'product_name': 'Pisang',
  'sku': 'jagung-001',
  'category_name': 'Buah',
  'current_stock': 9,
  'low_stock_threshold': 10,
};

const _saleMovement = {
  'id': 'movement-1',
  'product_id': 'product-1',
  'product_name': 'Pisang',
  'sku': 'jagung-001',
  'type': 'stock_out',
  'movement_type': 'sale',
  'quantity_delta': -1,
  'before_stock': 10,
  'after_stock': 9,
  'resulting_stock': 9,
  'reason': 'Sale RF-2026-0001',
  'performed_by': 'Cashier',
  'created_at': '2026-12-10T10:00:00+07:00',
};

const _transaction = {
  'id': 'txn-1',
  'receipt_number': 'RF-2026-0001',
  'cashier_name': 'Cashier',
  'items': [],
  'subtotal': '15000.00',
  'discount_amount': '0.00',
  'tax_amount': '0.00',
  'grand_total': '15000.00',
  'payment_method': 'cash',
  'payment_status': 'paid',
  'amount_tendered': '15000.00',
  'change_due': '0.00',
  'created_at': '2026-12-10T10:00:00+07:00',
};

ApiClient _apiClient(HttpClientAdapter adapter) => ApiClient(
      config: _config,
      tokenStorage: InMemoryTokenStorage(),
      onSessionExpired: () {},
      httpClientAdapter: adapter,
    );

ResponseBody _json(Object body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.respond);

  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}
