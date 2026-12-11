import 'package:equatable/equatable.dart';

/// Prepared context for future multi-store switching and localization/currency.
class StoreContext extends Equatable {
  const StoreContext({
    required this.storeId,
    required this.storeName,
    required this.currencyCode,
    required this.currencySymbol,
    required this.decimalDigits,
    required this.taxRatePercent,
    required this.localeCode,
  });

  final String storeId;
  final String storeName;
  final String currencyCode;
  final String currencySymbol;
  final int decimalDigits;
  final double taxRatePercent;
  final String localeCode;

  static const StoreContext defaultStore = StoreContext(
    storeId: 'store-001',
    storeName: 'RetailFlow Flagship Store',
    currencyCode: 'USD',
    currencySymbol: r'$',
    decimalDigits: 2,
    taxRatePercent: 8.5,
    localeCode: 'en_US',
  );

  static const StoreContext empty = StoreContext(
    storeId: '',
    storeName: 'No store selected',
    currencyCode: 'IDR',
    currencySymbol: 'Rp',
    decimalDigits: 0,
    taxRatePercent: 0,
    localeCode: 'id_ID',
  );

  StoreContext copyWith({
    String? storeId,
    String? storeName,
    String? currencyCode,
    String? currencySymbol,
    int? decimalDigits,
    double? taxRatePercent,
    String? localeCode,
  }) {
    return StoreContext(
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      decimalDigits: decimalDigits ?? this.decimalDigits,
      taxRatePercent: taxRatePercent ?? this.taxRatePercent,
      localeCode: localeCode ?? this.localeCode,
    );
  }

  @override
  List<Object?> get props => [
        storeId,
        storeName,
        currencyCode,
        currencySymbol,
        decimalDigits,
        taxRatePercent,
        localeCode,
      ];
}
