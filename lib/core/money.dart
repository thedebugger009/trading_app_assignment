/// Money helpers. Every amount in the app is an integer number of paise
/// (1 rupee = 100 paise), so no floating point value ever touches a balance,
/// price, order value or P&L.

/// Integer division rounded half away from zero. [b] must be positive.
int divRound(int a, int b) {
  final r = (a.abs() * 2 + b) ~/ (b * 2);
  return a < 0 ? -r : r;
}

/// Indian digit grouping for a non-negative whole number: 1234567 -> 12,34,567.
String groupIndian(int value) {
  final digits = value.toString();
  if (digits.length <= 3) return digits;
  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$lastThree';
}

/// Formats paise as rupees, e.g. 12345678 -> ₹1,23,456.78.
String money(int paise, {bool signed = false}) {
  final sign = paise < 0 ? '-' : (signed && paise > 0 ? '+' : '');
  final value = paise.abs();
  final fraction = (value % 100).toString().padLeft(2, '0');
  return '$sign₹${groupIndian(value ~/ 100)}.$fraction';
}

/// Formats basis points (1 bp = 0.01%) as a percentage, e.g. 245 -> 2.45%.
String percent(int basisPoints, {bool signed = false}) {
  final sign = basisPoints < 0 ? '-' : (signed && basisPoints > 0 ? '+' : '');
  final value = basisPoints.abs();
  return '$sign${value ~/ 100}.${(value % 100).toString().padLeft(2, '0')}%';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// e.g. "1 Dec, 2:42 PM".
String formatDateTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final suffix = t.hour >= 12 ? 'PM' : 'AM';
  return '${t.day} ${_months[t.month - 1]}, $hour:$minute $suffix';
}
