import 'package:intl/intl.dart';

/// Money is kept as integer piastres everywhere, same as the POS app.
class Money {
  const Money(this.piastres);

  final int piastres;

  static final NumberFormat _plain = NumberFormat.decimalPattern('en');
  static final NumberFormat _decimals =
      NumberFormat('#,##0.00', 'en');

  /// Parses an API decimal (12.34) or an already-integer piastre value.
  static Money fromApi(Object? value) {
    if (value == null) return const Money(0);
    if (value is int) return Money(value * 100);
    if (value is num) return Money((value * 100).round());
    final parsed = double.tryParse(value.toString().replaceAll(',', ''));
    return Money(((parsed ?? 0) * 100).round());
  }

  double get asDouble => piastres / 100;

  bool get isWhole => piastres % 100 == 0;

  /// Western digits, thousands separators, no currency symbol.
  String get formatted => isWhole
      ? _plain.format(piastres ~/ 100)
      : _decimals.format(asDouble);

  bool get isNegative => piastres < 0;

  @override
  String toString() => formatted;
}

/// Percent values arrive as integers or decimals; render without a stray ".0".
String formatPercent(num value) {
  final rounded = value.roundToDouble();
  final text = (rounded - value).abs() < 0.05
      ? rounded.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return text;
}
