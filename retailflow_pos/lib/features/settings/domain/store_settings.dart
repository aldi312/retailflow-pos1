import 'package:equatable/equatable.dart';

import '../../../shared/models/store_context.dart';

class StoreSettings extends Equatable {
  const StoreSettings({
    required this.storeName,
    required this.address,
    required this.phone,
    required this.email,
    required this.currencyCode,
    required this.currencySymbol,
    required this.taxRatePercent,
    required this.taxLabel,
    required this.receiptHeader,
    required this.receiptFooter,
  });

  final String storeName;
  final String address;
  final String phone;
  final String email;
  final String currencyCode;
  final String currencySymbol;
  final double taxRatePercent;
  final String taxLabel;
  final String receiptHeader;
  final String receiptFooter;

  static const StoreSettings defaults = StoreSettings(
    storeName: 'RetailFlow Flagship Store',
    address: '420 Market Street, Suite 12, San Francisco, CA',
    phone: '+1 (555) 234-8910',
    email: 'hello@retailflow.store',
    currencyCode: 'USD',
    currencySymbol: r'$',
    taxRatePercent: 8.5,
    taxLabel: 'Sales Tax',
    receiptHeader: 'Thank you for shopping with us!',
    receiptFooter: 'Returns accepted within 14 days with original receipt.',
  );

  StoreContext toStoreContext() {
    return StoreContext(
      storeId: 'store-001',
      storeName: storeName,
      currencyCode: currencyCode,
      currencySymbol: currencySymbol,
      decimalDigits: currencyCode == 'JPY' || currencyCode == 'IDR' ? 0 : 2,
      taxRatePercent: taxRatePercent,
      localeCode: 'en_US',
    );
  }

  factory StoreSettings.fromJson(Map<String, dynamic> json) {
    return StoreSettings(
      storeName: (json['store_name'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      currencyCode: (json['currency_code'] ?? 'IDR').toString(),
      currencySymbol: (json['currency_symbol'] ?? 'Rp').toString(),
      taxRatePercent: double.tryParse(
            (json['tax_rate_percent'] ?? 0).toString(),
          ) ??
          0,
      taxLabel: (json['tax_label'] ?? 'Pajak').toString(),
      receiptHeader: (json['receipt_header'] ?? '').toString(),
      receiptFooter: (json['receipt_footer'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toPayload() => {
        'store_name': storeName.trim(),
        'address': address.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'currency_code': currencyCode.trim(),
        'currency_symbol': currencySymbol.trim(),
        'tax_rate_percent': taxRatePercent,
        'tax_label': taxLabel.trim(),
        'receipt_header': receiptHeader.trim(),
        'receipt_footer': receiptFooter.trim(),
      };

  Map<String, dynamic> toApiPayload() => {
        'store_name': storeName.trim(),
        'address': address.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'tax_rate_percent': taxRatePercent.toStringAsFixed(2),
      };

  StoreSettings copyWith({
    String? storeName,
    String? address,
    String? phone,
    String? email,
    String? currencyCode,
    String? currencySymbol,
    double? taxRatePercent,
    String? taxLabel,
    String? receiptHeader,
    String? receiptFooter,
  }) {
    return StoreSettings(
      storeName: storeName ?? this.storeName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      taxRatePercent: taxRatePercent ?? this.taxRatePercent,
      taxLabel: taxLabel ?? this.taxLabel,
      receiptHeader: receiptHeader ?? this.receiptHeader,
      receiptFooter: receiptFooter ?? this.receiptFooter,
    );
  }

  @override
  List<Object?> get props => [
        storeName,
        address,
        phone,
        email,
        currencyCode,
        currencySymbol,
        taxRatePercent,
        taxLabel,
        receiptHeader,
        receiptFooter,
      ];
}
