import '../../domain/entities/doctor_details.dart';

/// Turns domain values into the text shown on screen.
abstract final class Formatters {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _currencySymbols = {'USD': r'$', 'EUR': '€', 'MDL': 'L'};

  /// 2026-10-22 -> "22 October, 2026"
  static String longDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]}, ${date.year}';

  /// Money(120, USD) -> "$120.00"
  static String money(Money money) {
    final symbol = _currencySymbols[money.currency];
    final amount = money.amount.toStringAsFixed(2);
    return symbol == null ? '$amount ${money.currency}' : '$symbol$amount';
  }
}
