# Trading App

A Flutter app with a mock live market feed: watchlists, a live market overview,
a Buy/Sell ticket, and holdings with live P&L.

## Run

```
flutter pub get
flutter run
```

Nothing else to set up: there is no backend, and all state is kept on the device.

```
flutter test     # unit and widget tests
flutter analyze  # static checks
```

## Features

| Tab | What it does |
|---|---|
| **Watchlist** | Several lists you can create, rename (pencil icon, or long-press a tab) and delete. Add stocks from a picker of all 10 symbols, drag to reorder, and swipe to remove (with undo). Tap a row to open the ticket. |
| **Market** | Live prices for all 10 stocks with a green/red flash on every tick, plus search and Gainers/Losers filters. The speed icon sets the tick rate. |
| **Buy/Sell** | Every stock, with Buy and Sell tabs that open the ticket on the matching side. |
| **Holdings** | Qty, avg cost, LTP, current value, and P&L in ₹ and %. Sort by P&L (default), symbol or value. A summary at the top shows the totals. |

The ticket shows the live LTP and the order value as you type, validates inline
(balance for Buy, quantity held for Sell, whole numbers above 0 only), and opens
a confirmation screen when the order executes.

## Structure

```
lib/
  main.dart                  app setup, theme, providers
  models/                    Stock, Holding, Order, Watchlist (immutable)
  services/
    market_data_service.dart mock feed: the only source of prices
    portfolio_service.dart   wallet, holdings, orders, order validation
    watchlist_service.dart   watchlist CRUD and reorder
    persistence_service.dart SharedPreferences JSON storage
  screens/                   one file per screen
  widgets/
    live_builders.dart       LiveStockBuilder, LiveValueBuilder, TickSelector
    stock_row.dart, price_flash.dart, empty_state.dart
  utils/
    decimal.dart             Money (integer paise)
    constants.dart           symbols, start prices, tick rate
```

## Design notes

**Market feed.** `MarketDataService` keeps one `ValueNotifier<Stock>` per symbol,
and every tick moves every stock. Prices follow a random walk whose step size
scales with the tick interval, capped at ±10% from the previous close. A separate
`ticks` notifier fires once per batch, for things that need several prices at
once.

**Tick rate.** The default is `kTickIntervalMs` in `utils/constants.dart`: 500 ms,
or 2 ticks/sec per stock. You can change it at runtime from the speed icon on the
Market screen. The 200 ms (5/sec per stock, 50/sec overall) and 100 ms
(10/sec per stock, 100/sec overall) presets are the stress levels.

**Only the affected rows rebuild.** Each row wraps its content in a
`LiveStockBuilder` for its own symbol, so a TCS tick rebuilds only TCS rows. Lists
whose order or contents depend on prices (Holdings sorted by P&L, the Market
Gainers/Losers filter) use `TickSelector`. It recomputes once per batch and
rebuilds the list only when the symbol order actually changes. Rows also sit
inside a `RepaintBoundary`.

**Hidden screens cost nothing.** The live builders check `TickerMode`, so inactive
tabs and routes covered by another route ignore ticks. When a screen becomes
visible again it rebuilds once with the latest price, so it never shows stale
values.

**Reorder safety.** Rows are keyed by symbol and look up their price by symbol,
so a dragged row takes its price subscription with it. Two lists that contain the
same stock read the same notifier and always match.

**Money.** `Money` stores integer paise, so addition and multiplication by a
quantity are exact. A holding stores its exact total cost, and the average cost
is derived from it (rounded half-up for display only), so invested amounts and
P&L never drift. Persistence also stores paise as integers. Values saved by older
versions as doubles are still read.

**Orders.** The ticket shows a live price, but on submit it reads the LTP from
the feed at that moment. `PortfolioService.placeOrder` validates the order again
and throws `OrderRejected` with a message the user can read.

**Persistence and edge cases.** Watchlists, holdings, orders and the balance are
saved on every change. The default watchlist is created only on first launch, so
deleting every list sticks. Corrupt saved entries are skipped one by one instead
of wiping all data, and unknown symbols are dropped.
