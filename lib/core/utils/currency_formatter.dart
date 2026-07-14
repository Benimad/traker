import 'package:intl/intl.dart';
import 'package:pocketflow/core/constants/app_constants.dart';

/// Formats amounts using the currency selected in Settings.
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Full precision, e.g. `$1,234.56`.
  static String format(double amount, String currencyCode) {
    final info = AppConstants.currencyByCode(currencyCode);
    final formatter = NumberFormat.currency(
      symbol: info.symbol,
      decimalDigits: info.code == 'JPY' ? 0 : 2,
    );
    return formatter.format(amount);
  }

  /// Compact form for chart labels, e.g. `$1.2K`.
  static String compact(double amount, String currencyCode) {
    final info = AppConstants.currencyByCode(currencyCode);
    return '${info.symbol}${NumberFormat.compact().format(amount)}';
  }

  /// Signed variant used by transaction tiles: `+ $12.00` / `- $8.50`.
  static String signed(double amount, String currencyCode,
      {required bool isIncome}) {
    return '${isIncome ? '+' : '-'} ${format(amount.abs(), currencyCode)}';
  }
}
