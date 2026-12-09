/// Fixed-point money value with 2 decimal places, stored as integer paise.
///
/// All arithmetic is done on integers, so there is no floating-point drift.
/// Doubles are only used at the edges (display percentages, mock feed).
class Money implements Comparable<Money> {
  /// Value in paise (1/100 ₹).
  final int cents;

  const Money.fromCents(this.cents);

  factory Money.fromDouble(double value) =>
      Money.fromCents((value * 100).round());

  factory Money.fromString(String s) {
    final cleaned = s.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return const Money.fromCents(0);
    final negative = cleaned.startsWith('-');
    final parts = cleaned.replaceFirst('-', '').split('.');
    final rupees = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
    var paise = 0;
    if (parts.length > 1) {
      final frac = parts[1].padRight(2, '0').substring(0, 2);
      paise = int.tryParse(frac) ?? 0;
    }
    final total = rupees * 100 + paise;
    return Money.fromCents(negative ? -total : total);
  }

  factory Money.zero() => const Money.fromCents(0);

  double get asDouble => cents / 100.0;

  Money operator +(Money other) => Money.fromCents(cents + other.cents);
  Money operator -(Money other) => Money.fromCents(cents - other.cents);
  Money operator -() => Money.fromCents(-cents);

  /// Multiply by an integer quantity: exact, no rounding.
  Money operator *(int qty) => Money.fromCents(cents * qty);

  /// Divide by an integer quantity, rounding half away from zero to the paisa.
  Money divideBy(int qty) {
    if (qty == 0) throw ArgumentError('Cannot divide money by zero');
    final q = cents ~/ qty;
    final r = cents.remainder(qty);
    if (r.abs() * 2 >= qty.abs()) {
      return Money.fromCents(q + ((cents < 0) != (qty < 0) ? -1 : 1));
    }
    return Money.fromCents(q);
  }

  /// Ratio of this to [other] as a percentage (for display only).
  double percentOf(Money other) =>
      other.cents == 0 ? 0.0 : cents * 100 / other.cents;

  bool operator >(Money other) => cents > other.cents;
  bool operator <(Money other) => cents < other.cents;
  bool operator >=(Money other) => cents >= other.cents;
  bool operator <=(Money other) => cents <= other.cents;
  bool get isZero => cents == 0;
  bool get isNegative => cents < 0;
  bool get isPositive => cents > 0;
  Money get abs => Money.fromCents(cents.abs());

  @override
  int compareTo(Money other) => cents.compareTo(other.cents);

  /// Plain value with Indian digit grouping, e.g. `-12,34,567.89`.
  @override
  String toString() {
    final absCents = cents.abs();
    final rupees = (absCents ~/ 100).toString();
    final paise = (absCents % 100).toString().padLeft(2, '0');
    final sign = cents < 0 ? '-' : '';
    return '$sign${_groupIndian(rupees)}.$paise';
  }

  String format({bool withSymbol = true, bool showPlus = false}) {
    final sign = cents < 0 ? '-' : (showPlus && cents > 0 ? '+' : '');
    final body = abs.toString();
    return '$sign${withSymbol ? '₹' : ''}$body';
  }

  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(',')},$last3';
  }

  @override
  bool operator ==(Object other) => other is Money && cents == other.cents;

  @override
  int get hashCode => cents.hashCode;
}
