import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/models/order.dart';
import 'package:trading_app/services/portfolio_service.dart';
import 'package:trading_app/utils/constants.dart';
import 'package:trading_app/utils/decimal.dart';

Money rs(String s) => Money.fromString(s);

void main() {
  late PortfolioService portfolio;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    portfolio = PortfolioService();
    await portfolio.load();
  });

  test('starts with the initial balance', () {
    expect(portfolio.balance.cents, kInitialBalanceCents);
    expect(portfolio.holdings, isEmpty);
  });

  test('buy deducts qty × LTP and creates a holding', () async {
    await portfolio.placeOrder(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 3,
      ltp: rs('3850.75'),
    );
    expect(portfolio.balance, rs('1000000.00') - rs('11552.25'));
    final h = portfolio.getHolding('TCS')!;
    expect(h.quantity, 3);
    expect(h.avgCost, rs('3850.75'));
  });

  test('second buy updates quantity and weighted average cost', () async {
    await portfolio.placeOrder(
        symbol: 'ITC', side: OrderSide.buy, quantity: 1, ltp: rs('455.30'));
    await portfolio.placeOrder(
        symbol: 'ITC', side: OrderSide.buy, quantity: 2, ltp: rs('455.31'));
    final h = portfolio.getHolding('ITC')!;
    expect(h.quantity, 3);
    expect(h.invested, rs('1365.92')); // exact total paid
    expect(h.avgCost, rs('455.31')); // 455.3066… rounded
  });

  test('buy above balance is rejected and changes nothing', () async {
    expect(
      () => portfolio.placeOrder(
        symbol: 'LT',
        side: OrderSide.buy,
        quantity: 1000,
        ltp: rs('3520.90'),
      ),
      throwsA(isA<OrderRejected>()),
    );
    expect(portfolio.balance.cents, kInitialBalanceCents);
    expect(portfolio.orders, isEmpty);
  });

  test('sell more than held is rejected', () async {
    await portfolio.placeOrder(
        symbol: 'SBIN', side: OrderSide.buy, quantity: 5, ltp: rs('780.60'));
    expect(
      portfolio.validate(
          symbol: 'SBIN', side: OrderSide.sell, quantity: 6, ltp: rs('780')),
      isNotNull,
    );
    expect(
      portfolio.validate(
          symbol: 'INFY', side: OrderSide.sell, quantity: 1, ltp: rs('1600')),
      isNotNull,
    );
  });

  test('zero and negative quantity are rejected', () {
    for (final q in [0, -1]) {
      expect(
        portfolio.validate(
            symbol: 'TCS', side: OrderSide.buy, quantity: q, ltp: rs('100')),
        isNotNull,
      );
    }
  });

  test('selling everything removes the holding and credits balance', () async {
    await portfolio.placeOrder(
        symbol: 'INFY', side: OrderSide.buy, quantity: 4, ltp: rs('1620.25'));
    await portfolio.placeOrder(
        symbol: 'INFY', side: OrderSide.sell, quantity: 4, ltp: rs('1630.00'));
    expect(portfolio.getHolding('INFY'), isNull);
    expect(portfolio.balance, rs('1000000.00') + rs('39.00'));
    expect(portfolio.orders, hasLength(2));
  });

  test('partial sell keeps the average cost', () async {
    await portfolio.placeOrder(
        symbol: 'TCS', side: OrderSide.buy, quantity: 3, ltp: rs('100.01'));
    await portfolio.placeOrder(
        symbol: 'TCS', side: OrderSide.sell, quantity: 1, ltp: rs('120.00'));
    final h = portfolio.getHolding('TCS')!;
    expect(h.quantity, 2);
    expect(h.avgCost, rs('100.01'));
  });

  test('balance, holdings and orders survive a restart', () async {
    await portfolio.placeOrder(
        symbol: 'AXISBANK', side: OrderSide.buy, quantity: 2, ltp: rs('1120.80'));

    final restarted = PortfolioService();
    await restarted.load();
    expect(restarted.balance, portfolio.balance);
    expect(restarted.getHolding('AXISBANK')!.invested, rs('2241.60'));
    expect(restarted.orders.single.price, rs('1120.80'));
  });
}
