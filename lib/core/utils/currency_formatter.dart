import 'package:intl/intl.dart';

/// Formats a raw amount (as the backend sends it — a String or num, possibly
/// with its own decimals) with thousand separators, e.g. "4000" -> "4,000"
/// and "4000.5" -> "4,000.5". Whole amounts show no decimal places.
String formatAmount(dynamic amount) {
  final value = amount is num
      ? amount.toDouble()
      : double.tryParse(amount?.toString().replaceAll(',', '') ?? '') ?? 0.0;

  final pattern = value == value.roundToDouble() ? '#,##0' : '#,##0.##';
  return NumberFormat(pattern).format(value);
}
