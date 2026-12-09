import 'package:flutter/foundation.dart';

import '../models/holding.dart';
import '../models/order.dart';
import '../utils/decimal.dart';
import 'persistence_service.dart';

/// Thrown when an order fails validation. [message] is shown to the user.
class OrderRejected implements Exception {
  final String message;
  const OrderRejected(this.message);

  @override
  String toString() => message;
}

/// Wallet balance, holdings and order history.
class PortfolioService extends ChangeNotifier {
  PortfolioService({PersistenceService? persistence})
    : _persist = persistence ?? PersistenceService();

  final PersistenceService _persist;

  Money _balance = Money.zero();
  final Map<String, Holding> _holdings = {};
  final List<Order> _orders = [];
  bool _loaded = false;

  Money get balance => _balance;
  List<Holding> get holdings => List.unmodifiable(_holdings.values);
  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoaded => _loaded;

  Future<void> load() async {
    _balance = await _persist.loadBalance();
    _holdings
      ..clear()
      ..addEntries(
        (await _persist.loadHoldings()).map((h) => MapEntry(h.symbol, h)),
      );
    _orders
      ..clear()
      ..addAll(await _persist.loadOrders());
    _loaded = true;
    notifyListeners();
  }

  Holding? getHolding(String symbol) => _holdings[symbol];

  int quantityHeld(String symbol) => _holdings[symbol]?.quantity ?? 0;

  /// Returns why an order would be rejected, or null if it is valid.
  String? validate({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money ltp,
  }) {
    if (quantity <= 0) return 'Quantity must be a whole number above 0';
    if (!ltp.isPositive) return 'Price unavailable, try again';
    if (side == OrderSide.buy) {
      final value = ltp * quantity;
      if (value > _balance) {
        return 'Insufficient balance: order value ${value.format()}, '
            'available ${_balance.format()}';
      }
    } else {
      final held = quantityHeld(symbol);
      if (held == 0) return 'You do not hold any $symbol shares';
      if (quantity > held) return 'You can sell at most $held $symbol shares';
    }
    return null;
  }

  /// Executes a market order at [ltp] and persists the result.
  /// Throws [OrderRejected] if validation fails.
  Future<Order> placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money ltp,
  }) async {
    final error = validate(
      symbol: symbol,
      side: side,
      quantity: quantity,
      ltp: ltp,
    );
    if (error != null) throw OrderRejected(error);

    final value = ltp * quantity;
    if (side == OrderSide.buy) {
      _balance = _balance - value;
      final existing = _holdings[symbol];
      _holdings[symbol] = existing == null
          ? Holding(symbol: symbol, quantity: quantity, totalCost: value)
          : existing.buy(quantity, ltp);
    } else {
      _balance = _balance + value;
      final remaining = _holdings[symbol]!.sell(quantity);
      if (remaining.quantity == 0) {
        _holdings.remove(symbol);
      } else {
        _holdings[symbol] = remaining;
      }
    }

    final order = Order(
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: ltp,
      balanceAfter: _balance,
    );
    _orders.insert(0, order);
    notifyListeners();

    await Future.wait([
      _persist.saveBalance(_balance),
      _persist.saveHoldings(_holdings.values.toList()),
      _persist.saveOrders(_orders),
    ]);
    return order;
  }
}
