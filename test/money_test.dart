import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/utils/decimal.dart';

void main() {
  group('Money', () {
    test('adds decimals without floating-point drift', () {
      // 0.1 + 0.2 != 0.3 in doubles; it must be exact here.
      final sum = Money.fromString('0.10') + Money.fromString('0.20');
      expect(sum, Money.fromString('0.30'));
      expect(sum.cents, 30);
    });

    test('multiplies by quantity exactly', () {
      expect((Money.fromString('2850.55') * 7).cents, 1995385);
      // 1,000,000 × 0.01 accumulates no error.
      var total = Money.zero();
      for (var i = 0; i < 1000000; i++) {
        total = total + const Money.fromCents(1);
      }
      expect(total, Money.fromString('10000.00'));
    });

    test('divides with half-up rounding to the paisa', () {
      expect(const Money.fromCents(1000).divideBy(3).cents, 333);
      expect(const Money.fromCents(1001).divideBy(2).cents, 501);
      expect(const Money.fromCents(-1001).divideBy(2).cents, -501);
    });

    test('formats with Indian grouping and sign', () {
      expect(const Money.fromCents(123456789).format(), '₹12,34,567.89');
      expect(const Money.fromCents(-5050).format(), '-₹50.50');
      expect(const Money.fromCents(5050).format(showPlus: true), '+₹50.50');
      expect(const Money.fromCents(5).toString(), '0.05');
    });

    test('parses strings', () {
      expect(Money.fromString('1,234.5').cents, 123450);
      expect(Money.fromString('-0.75').cents, -75);
      expect(Money.fromString('').cents, 0);
    });
  });
}
