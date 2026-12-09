import '../utils/decimal.dart';

/// A position in one stock. Cost is tracked as the exact total paid
/// ([totalCost]) so that invested amount and P&L never drift; the average
/// cost shown to the user is derived from it.
class Holding {
  final String symbol;
  final int quantity;
  final Money totalCost;

  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalCost,
  });

  Money get avgCost => totalCost.divideBy(quantity);

  Money get invested => totalCost;

  Money currentValue(Money ltp) => ltp * quantity;

  Money pnl(Money ltp) => currentValue(ltp) - invested;

  double pnlPercent(Money ltp) => pnl(ltp).percentOf(invested);

  /// Adds [qty] shares bought at [price].
  Holding buy(int qty, Money price) => Holding(
    symbol: symbol,
    quantity: quantity + qty,
    totalCost: totalCost + price * qty,
  );

  /// Removes [qty] shares. Cost basis shrinks proportionally, so the average
  /// cost of the remaining shares does not change.
  Holding sell(int qty) {
    final remaining = quantity - qty;
    final remainingCost = Money.fromCents(
      (totalCost.cents * remaining / quantity).round(),
    );
    return Holding(
      symbol: symbol,
      quantity: remaining,
      totalCost: remainingCost,
    );
  }

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'quantity': quantity,
    'totalCostCents': totalCost.cents,
  };

  factory Holding.fromJson(Map<String, dynamic> json) {
    final quantity = json['quantity'] as int;
    final Money totalCost;
    if (json['totalCostCents'] != null) {
      totalCost = Money.fromCents(json['totalCostCents'] as int);
    } else {
      // Older format stored a rounded average cost as a double.
      totalCost =
          Money.fromDouble((json['avgCost'] as num).toDouble()) * quantity;
    }
    return Holding(
      symbol: json['symbol'] as String,
      quantity: quantity,
      totalCost: totalCost,
    );
  }
}
