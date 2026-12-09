import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/stock.dart';
import '../utils/constants.dart';
import '../utils/decimal.dart';

/// Mock market-data feed and the single source of prices for the whole app.
///
/// Every symbol has its own [ValueListenable], so a widget that shows one
/// stock rebuilds only when that stock ticks. [ticks] fires once per batch,
/// after all symbols in the batch were updated, for widgets that depend on
/// several prices at once (sorting, portfolio totals).
class MarketDataService {
  MarketDataService({Random? random}) : _rng = random ?? Random() {
    for (final symbol in kSymbols) {
      final start = Money.fromCents(kStartPricesCents[symbol]!);
      _notifiers[symbol] = ValueNotifier(
        Stock(symbol: symbol, ltp: start, prevClose: start),
      );
    }
  }

  /// App-wide instance. Tests can create their own.
  static final MarketDataService instance = MarketDataService();

  final Random _rng;
  final Map<String, ValueNotifier<Stock>> _notifiers = {};
  final ValueNotifier<int> _ticks = ValueNotifier(0);
  final ValueNotifier<int> _intervalMs = ValueNotifier(kTickIntervalMs);
  Timer? _timer;

  /// Largest allowed move away from the previous close (circuit limit).
  static const double _circuitLimit = 0.10;

  /// Typical move per tick at the default rate (0.08%).
  static const double _baseVolatility = 0.0008;

  /// Price of one symbol, updated in place on every tick.
  ValueListenable<Stock> listenable(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown symbol');
    }
    return notifier;
  }

  /// Latest snapshot of one symbol.
  Stock stock(String symbol) => listenable(symbol).value;

  /// Fires once per tick batch. The value is the batch number.
  ValueListenable<int> get ticks => _ticks;

  /// Current tick interval in milliseconds.
  ValueListenable<int> get tickIntervalMs => _intervalMs;

  bool get isRunning => _timer != null;

  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(
      Duration(milliseconds: _intervalMs.value),
      (_) => tick(),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Changes the tick rate at runtime (debug setting).
  void setTickInterval(int ms) {
    if (ms <= 0) throw ArgumentError.value(ms, 'ms', 'Must be positive');
    if (ms == _intervalMs.value) return;
    _intervalMs.value = ms;
    if (_timer != null) {
      stop();
      start();
    }
  }

  /// Moves every symbol once. Public so tests can drive the feed by hand.
  @visibleForTesting
  void tick() {
    // Scale volatility with the interval so faster ticks give smaller moves
    // and the price path looks similar at any rate.
    final volatility = _baseVolatility * sqrt(_intervalMs.value / 500);

    for (final notifier in _notifiers.values) {
      final stock = notifier.value;
      final current = stock.ltp.asDouble;
      final prevClose = stock.prevClose.asDouble;

      // Roughly normal step: sum of three uniforms, centred on zero.
      final step =
          (_rng.nextDouble() + _rng.nextDouble() + _rng.nextDouble() - 1.5) /
          1.5;
      var next = current * (1 + step * volatility * 2);

      final upper = prevClose * (1 + _circuitLimit);
      final lower = prevClose * (1 - _circuitLimit);
      next = next.clamp(lower, upper);

      notifier.value = stock.tick(Money.fromDouble(next));
    }
    _ticks.value++;
  }

  /// Sets one symbol to an exact price. For tests.
  @visibleForTesting
  void setPrice(String symbol, Money price) {
    final notifier = _notifiers[symbol]!;
    notifier.value = notifier.value.tick(price);
    _ticks.value++;
  }

  void dispose() {
    stop();
    for (final n in _notifiers.values) {
      n.dispose();
    }
    _ticks.dispose();
    _intervalMs.dispose();
  }
}
