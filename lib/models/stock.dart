import '../utils/decimal.dart';

/// Immutable price snapshot for one symbol, produced by the market feed.
class Stock {
  final String symbol;
  final Money ltp;
  final Money prevClose;

  /// Direction of the most recent tick: 1 = up, -1 = down, 0 = unchanged.
  final int lastTickDirection;

  /// Increments on every tick for this symbol, so widgets can tell a new
  /// tick apart from a rebuild that carries the same price.
  final int seq;

  const Stock({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    this.lastTickDirection = 0,
    this.seq = 0,
  });

  Money get change => ltp - prevClose;

  double get changePercent => change.percentOf(prevClose);

  bool get isUp => change.isPositive;
  bool get isDown => change.isNegative;

  /// Returns the next snapshot after a tick to [newLtp].
  Stock tick(Money newLtp) => Stock(
    symbol: symbol,
    ltp: newLtp,
    prevClose: prevClose,
    lastTickDirection: newLtp.compareTo(ltp).sign,
    seq: seq + 1,
  );
}
