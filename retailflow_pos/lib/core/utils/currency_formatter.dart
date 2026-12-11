import 'package:intl/intl.dart';

import '../../shared/models/store_context.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static String format(
    num amount, {
    StoreContext store = StoreContext.defaultStore,
  }) {
    final formatter = NumberFormat.currency(
      locale: store.localeCode,
      symbol: store.currencySymbol,
      decimalDigits: store.decimalDigits,
    );
    return formatter.format(amount);
  }

  static String formatCompact(
    num amount, {
    StoreContext store = StoreContext.defaultStore,
  }) {
    final formatter = NumberFormat.compactCurrency(
      locale: store.localeCode,
      symbol: store.currencySymbol,
      decimalDigits: 1,
    );
    return formatter.format(amount);
  }
}
