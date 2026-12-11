import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:retailflow_pos/app/config/app_config.dart';
import 'package:retailflow_pos/features/settings/domain/store_settings.dart';
import 'package:retailflow_pos/features/transactions/domain/transaction.dart';
import 'package:retailflow_pos/shared/models/store_context.dart';
import 'package:retailflow_pos/shared/providers/core_providers.dart';
import 'package:retailflow_pos/shared/widgets/receipt_preview.dart';

void main() {
  testWidgets('receipt uses active Django store and Indonesian rupiah', (
    tester,
  ) async {
    final transaction = TransactionRecord.fromJson({
      'id': 'transaction-1',
      'receipt_number': 'RF-20261209-TEST',
      'cashier_name': 'Test Cashier',
      'items': [
        {
          'product_id': 'product-1',
          'product_name': 'Pisang',
          'sku': 'jagung-001',
          'unit_price': '15000.00',
          'quantity': 1,
          'line_total': '15000.00',
        },
      ],
      'subtotal': '15000.00',
      'discount_amount': '0.00',
      'tax_amount': '0.00',
      'grand_total': '15000.00',
      'payment_method': 'cash',
      'payment_status': 'paid',
      'amount_tendered': '15000.00',
      'change_due': '0.00',
      'created_at': '2026-12-09T17:17:06Z',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              apiBaseUrl: 'http://127.0.0.1:8000',
              useMockData: false,
              environmentName: 'test',
            ),
          ),
          storeContextProvider.overrideWithValue(
            const StoreContext(
              storeId: 'store-1',
              storeName: 'Toko RetailFlow',
              currencyCode: 'USD',
              currencySymbol: r'$',
              decimalDigits: 2,
              taxRatePercent: 0,
              localeCode: 'en_US',
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ReceiptPreviewCard(
                transaction: transaction,
                settings: StoreSettings.defaults,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Toko RetailFlow'), findsOneWidget);
    expect(find.textContaining('San Francisco'), findsNothing);
    expect(find.textContaining('555'), findsNothing);
    expect(find.text('Rp15.000'), findsNWidgets(4));
    expect(find.textContaining(r'$15,000.00'), findsNothing);
  });
}
