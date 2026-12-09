import 'package:uuid/uuid.dart';
import '../utils/decimal.dart';

enum OrderSide { buy, sell }

/// An executed market order.
class Order {
  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// LTP at the moment of submission.
  final Money price;

  /// quantity × price.
  final Money value;

  /// Wallet balance right after this order executed.
  final Money balanceAfter;

  final DateTime timestamp;

  Order({
    String? id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.balanceAfter,
    DateTime? timestamp,
  }) : id = id ?? const Uuid().v4(),
       value = price * quantity,
       timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'side': side.name,
    'quantity': quantity,
    'priceCents': price.cents,
    'balanceAfterCents': balanceAfter.cents,
    'timestamp': timestamp.toIso8601String(),
  };

  factory Order.fromJson(Map<String, dynamic> json) {
    Money readMoney(String centsKey, String legacyKey) {
      final cents = json[centsKey];
      if (cents is int) return Money.fromCents(cents);
      final legacy = json[legacyKey];
      return legacy is num ? Money.fromDouble(legacy.toDouble()) : Money.zero();
    }

    return Order(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: OrderSide.values.byName(json['side'] as String),
      quantity: json['quantity'] as int,
      price: readMoney('priceCents', 'price'),
      balanceAfter: readMoney('balanceAfterCents', 'balanceAfter'),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
