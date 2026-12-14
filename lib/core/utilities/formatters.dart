import 'package:intl/intl.dart';

/// Currency symbol/prefix for a currency code.
/// PKR is the default for Pakistan: "PKR 45,000".
String currencyPrefix(String code) {
  switch (code) {
    case 'USD':
      return '\$';
    case 'EUR':
      return '€';
    case 'GBP':
      return '£';
    case 'PKR':
    default:
      return 'PKR ';
  }
}

/// Format money: whole amounts have no decimals, fractional amounts show 2.
/// Examples: PKR 45,000 · PKR 1,250.50 · -PKR 500
String money(double amount, String currencyCode) {
  final bool negative = amount < 0;
  final double abs = amount.abs();
  final bool whole = abs == abs.roundToDouble();
  final String number =
      NumberFormat(whole ? '#,##0' : '#,##0.00', 'en_US').format(abs);
  return '${negative ? '-' : ''}${currencyPrefix(currencyCode)}$number';
}

/// Signed money for transaction rows: +PKR 5,000 / -PKR 500
String signedMoney(double amount, String currencyCode,
    {required bool isIncome}) {
  final String base = money(amount.abs(), currencyCode);
  return isIncome ? '+$base' : '-$base';
}

/// Compact number for chart axes: 45k, 1.2M
String compactNumber(double value) {
  if (value.abs() >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value.abs() >= 1000) {
    final double k = value / 1000;
    return k == k.roundToDouble()
        ? '${k.toStringAsFixed(0)}k'
        : '${k.toStringAsFixed(1)}k';
  }
  return value.toStringAsFixed(0);
}

String formatDate(DateTime date) => DateFormat('d MMM yyyy').format(date);
String formatDateTime(DateTime date) =>
    DateFormat('d MMM yyyy, h:mm a').format(date);
String formatDayShort(DateTime date) => DateFormat('EEE').format(date);
String formatMonthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

/// "Today", "Yesterday", or "Mon, 9 Dec" for grouped lists.
String dayLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (date.year == now.year) return DateFormat('EEE, d MMM').format(date);
  return DateFormat('EEE, d MMM yyyy').format(date);
}

/// Initials for the avatar, e.g. "Basit Shah" -> "BS".
String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return 'S';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
