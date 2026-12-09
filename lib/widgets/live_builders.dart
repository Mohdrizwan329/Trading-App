import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/stock.dart';
import '../services/market_data_service.dart';

/// Like [ValueListenableBuilder], but pauses while its subtree is hidden
/// (another tab of an [IndexedStack], or a route covered by another route).
///
/// Ticks that arrive while hidden are not rendered; when the subtree becomes
/// visible again it rebuilds once with the latest value, so the user never
/// sees stale prices and hidden screens cost nothing under load.
class LiveValueBuilder<T> extends StatefulWidget {
  const LiveValueBuilder({
    super.key,
    required this.listenable,
    required this.builder,
  });

  final ValueListenable<T> listenable;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<LiveValueBuilder<T>> createState() => _LiveValueBuilderState<T>();
}

class _LiveValueBuilderState<T> extends State<LiveValueBuilder<T>> {
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_onChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Rebuilds automatically after this call, picking up the latest value.
    _visible = TickerMode.of(context);
  }

  @override
  void didUpdateWidget(LiveValueBuilder<T> old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_onChange);
      widget.listenable.addListener(_onChange);
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (_visible && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.listenable.value);
}

/// Rebuilds only when [symbol] ticks.
class LiveStockBuilder extends StatelessWidget {
  const LiveStockBuilder({
    super.key,
    required this.symbol,
    required this.builder,
    this.feed,
  });

  final String symbol;
  final Widget Function(BuildContext context, Stock stock) builder;
  final MarketDataService? feed;

  @override
  Widget build(BuildContext context) => LiveValueBuilder<Stock>(
    listenable: (feed ?? MarketDataService.instance).listenable(symbol),
    builder: builder,
  );
}

/// Recomputes [select] on every feed tick batch but rebuilds [builder] only
/// when the selected value changes (compared with [equals]).
///
/// Used for things that depend on several prices at once, such as the order
/// of a list sorted by P&L or the set of stocks in a "Gainers" filter.
class TickSelector<R> extends StatefulWidget {
  const TickSelector({
    super.key,
    required this.select,
    required this.builder,
    this.equals,
    this.feed,
  });

  final R Function() select;
  final Widget Function(BuildContext context, R value) builder;
  final bool Function(R a, R b)? equals;
  final MarketDataService? feed;

  @override
  State<TickSelector<R>> createState() => _TickSelectorState<R>();
}

class _TickSelectorState<R> extends State<TickSelector<R>> {
  late R _value;
  bool _visible = true;

  ValueListenable<int> get _ticks =>
      (widget.feed ?? MarketDataService.instance).ticks;

  @override
  void initState() {
    super.initState();
    _value = widget.select();
    _ticks.addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context);
    if (_visible) _value = widget.select();
  }

  @override
  void didUpdateWidget(TickSelector<R> old) {
    super.didUpdateWidget(old);
    if (old.feed != widget.feed) {
      (old.feed ?? MarketDataService.instance).ticks.removeListener(_onTick);
      _ticks.addListener(_onTick);
    }
    // Inputs other than prices (sort mode, filter, holdings) may have changed.
    _value = widget.select();
  }

  @override
  void dispose() {
    _ticks.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (!_visible || !mounted) return;
    final next = widget.select();
    final same = widget.equals?.call(_value, next) ?? _value == next;
    if (!same) setState(() => _value = next);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
