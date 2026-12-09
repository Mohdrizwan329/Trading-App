import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/models/stock.dart';
import 'package:trading_app/services/market_data_service.dart';
import 'package:trading_app/utils/constants.dart';
import 'package:trading_app/utils/decimal.dart';
import 'package:trading_app/widgets/live_builders.dart';

void main() {
  test('every tick moves every stock and keeps prices in the circuit band',
      () {
    final feed = MarketDataService(random: Random(1));
    for (var i = 0; i < 5000; i++) {
      feed.tick();
    }
    for (final s in kSymbols) {
      final stock = feed.stock(s);
      expect(stock.seq, 5000);
      expect(stock.change.abs <= stock.prevClose.divideBy(10), isTrue);
    }
    expect(feed.ticks.value, 5000);
  });

  test('tick direction follows the price move', () {
    final feed = MarketDataService(random: Random(1));
    final start = feed.stock('TCS').ltp;
    feed.setPrice('TCS', start + const Money.fromCents(5));
    expect(feed.stock('TCS').lastTickDirection, 1);
    feed.setPrice('TCS', start);
    expect(feed.stock('TCS').lastTickDirection, -1);
  });

  testWidgets('a row rebuilds only when its own symbol ticks', (tester) async {
    final feed = MarketDataService(random: Random(1));
    final builds = <String, int>{'TCS': 0, 'INFY': 0};

    Widget row(String symbol) => LiveStockBuilder(
          feed: feed,
          symbol: symbol,
          builder: (context, Stock stock) {
            builds[symbol] = builds[symbol]! + 1;
            return Text('$symbol ${stock.ltp}');
          },
        );

    await tester.pumpWidget(MaterialApp(
      home: Column(children: [row('TCS'), row('INFY')]),
    ));
    expect(builds, {'TCS': 1, 'INFY': 1});

    feed.setPrice('TCS', Money.fromString('4000.00'));
    await tester.pump();
    expect(builds, {'TCS': 2, 'INFY': 1});
    expect(find.text('TCS 4,000.00'), findsOneWidget);
  });

  testWidgets('hidden rows skip ticks and show the latest price when shown',
      (tester) async {
    final feed = MarketDataService(random: Random(1));
    var builds = 0;
    final visible = ValueNotifier(true);

    await tester.pumpWidget(MaterialApp(
      home: ValueListenableBuilder<bool>(
        valueListenable: visible,
        builder: (_, v, _) => TickerMode(
          enabled: v,
          child: LiveStockBuilder(
            feed: feed,
            symbol: 'ITC',
            builder: (_, stock) {
              builds++;
              return Text('${stock.ltp}');
            },
          ),
        ),
      ),
    ));
    expect(builds, 1);

    visible.value = false;
    await tester.pump();
    final afterHide = builds;
    for (var i = 0; i < 20; i++) {
      feed.tick();
      await tester.pump();
    }
    expect(builds, afterHide, reason: 'no rebuilds while hidden');

    visible.value = true;
    await tester.pump();
    expect(find.text(feed.stock('ITC').ltp.toString()), findsOneWidget);
  });
}
