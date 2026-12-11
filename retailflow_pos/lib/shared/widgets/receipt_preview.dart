import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../providers/core_providers.dart';
import '../../features/settings/domain/store_settings.dart';
import '../../features/transactions/domain/transaction.dart';
import '../models/store_context.dart';

class ReceiptPreviewCard extends ConsumerWidget {
  const ReceiptPreviewCard({
    super.key,
    required this.transaction,
    required this.settings,
  });

  final TransactionRecord transaction;
  final StoreSettings settings;

  Future<void> _printReceipt(_ReceiptContent receipt) async {
    final store = receipt.store;
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(12),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              receipt.storeName,
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (receipt.address.isNotEmpty)
              pw.Text(
                receipt.address,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            if (receipt.phone.isNotEmpty)
              pw.Text(
                receipt.phone,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            if (receipt.header.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                receipt.header,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ],
            pw.Divider(),
            pw.Text(
              'Receipt: ${transaction.receiptNumber}',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.Text(
              'Date: ${DateFormatter.dateTime(transaction.createdAt)}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Cashier: ${transaction.cashierName}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            if (transaction.isDemoRecord)
              pw.Text(
                '*** DEMO RECEIPT — NOT A REAL SALE ***',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            pw.Divider(),
            ...transaction.items.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${item.quantity}x ${item.productName}',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ),
                    pw.Text(
                      CurrencyFormatter.format(item.lineTotal, store: store),
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              ),
            ),
            pw.Divider(),
            _pdfRow('Subtotal', transaction.subtotal, store),
            if (transaction.discountAmount > 0)
              _pdfRow('Discount', -transaction.discountAmount, store),
            _pdfRow(receipt.taxLabel, transaction.taxAmount, store),
            pw.SizedBox(height: 3),
            _pdfRow('TOTAL', transaction.grandTotal, store, bold: true),
            pw.Divider(),
            _pdfRow(
              'Paid (${transaction.paymentMethod.label})',
              transaction.amountTendered,
              store,
            ),
            if (transaction.changeDue > 0)
              _pdfRow('Change', transaction.changeDue, store),
            if (receipt.footer.isNotEmpty) ...[
              pw.SizedBox(height: 8),
              pw.Text(
                receipt.footer,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),
            ],
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  pw.Widget _pdfRow(
    String label,
    double amount,
    StoreContext store, {
    bool bold = false,
  }) {
    final style = pw.TextStyle(
      fontSize: bold ? 10 : 8,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.Text(CurrencyFormatter.format(amount, store: store), style: style),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeStore = ref.watch(storeContextProvider);
    final receipt = _ReceiptContent.fromSettings(
      settings: settings,
      activeStore: activeStore,
    );
    final store = receipt.store;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Receipt Preview', style: textTheme.titleMedium),
              OutlinedButton.icon(
                onPressed: () => _printReceipt(receipt),
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Print Receipt'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  receipt.storeName,
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                if (receipt.address.isNotEmpty)
                  Text(
                    receipt.address,
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                if (receipt.phone.isNotEmpty)
                  Text(
                    receipt.phone,
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                if (receipt.header.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    receipt.header,
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (transaction.isDemoRecord) ...[
                  const SizedBox(height: AppSpacing.xs),
                  const Center(
                    child: StatusBadge(
                      label: 'DEMO RECEIPT',
                      tone: BadgeTone.warning,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Receipt #: ${transaction.receiptNumber}',
                  style: textTheme.bodySmall,
                ),
                Text(
                  'Date: ${DateFormatter.dateTime(transaction.createdAt)}',
                  style: textTheme.bodySmall,
                ),
                Text(
                  'Cashier: ${transaction.cashierName}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                ...transaction.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.quantity} × ${item.productName}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          CurrencyFormatter.format(
                            item.lineTotal,
                            store: store,
                          ),
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                _ReceiptRow(
                  label: 'Subtotal',
                  value: CurrencyFormatter.format(
                    transaction.subtotal,
                    store: store,
                  ),
                ),
                if (transaction.discountAmount > 0)
                  _ReceiptRow(
                    label: 'Discount',
                    value:
                        '-${CurrencyFormatter.format(transaction.discountAmount, store: store)}',
                  ),
                _ReceiptRow(
                  label: receipt.taxLabel,
                  value: CurrencyFormatter.format(
                    transaction.taxAmount,
                    store: store,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                _ReceiptRow(
                  label: 'Grand Total',
                  value: CurrencyFormatter.format(
                    transaction.grandTotal,
                    store: store,
                  ),
                  bold: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                _ReceiptRow(
                  label: 'Payment (${transaction.paymentMethod.label})',
                  value: CurrencyFormatter.format(
                    transaction.amountTendered,
                    store: store,
                  ),
                ),
                if (transaction.changeDue > 0)
                  _ReceiptRow(
                    label: 'Change Due',
                    value: CurrencyFormatter.format(
                      transaction.changeDue,
                      store: store,
                    ),
                  ),
                if (receipt.footer.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    receipt.footer,
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptContent {
  const _ReceiptContent({
    required this.store,
    required this.storeName,
    required this.address,
    required this.phone,
    required this.taxLabel,
    required this.header,
    required this.footer,
  });

  final StoreContext store;
  final String storeName;
  final String address;
  final String phone;
  final String taxLabel;
  final String header;
  final String footer;

  factory _ReceiptContent.fromSettings({
    required StoreSettings settings,
    required StoreContext activeStore,
  }) {
    final isFallback = settings == StoreSettings.defaults;
    final configuredName = isFallback ? '' : settings.storeName.trim();
    final activeStoreName =
        activeStore.storeId.isEmpty ? '' : activeStore.storeName.trim();
    final storeName =
        configuredName.isNotEmpty ? configuredName : activeStoreName;

    return _ReceiptContent(
      store: activeStore.copyWith(
        storeName: storeName,
        currencyCode: 'IDR',
        currencySymbol: 'Rp',
        decimalDigits: 0,
        localeCode: 'id_ID',
      ),
      storeName: storeName,
      address: isFallback ? '' : settings.address.trim(),
      phone: isFallback ? '' : settings.phone.trim(),
      taxLabel: isFallback ? 'Pajak' : settings.taxLabel,
      header: isFallback ? '' : settings.receiptHeader.trim(),
      footer: isFallback ? '' : settings.receiptFooter.trim(),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = bold ? textTheme.titleMedium : textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
