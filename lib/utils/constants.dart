/// Interval between feed ticks, in milliseconds. Every stock gets a new
/// price on every tick, so the per-stock rate is `1000 / kTickIntervalMs`.
///
///   500 → 2 ticks/sec per stock  (20/sec overall, realistic)
///   200 → 5 ticks/sec per stock  (50/sec overall, stress)
///   100 → 10 ticks/sec per stock (100/sec overall, heavy stress)
///
/// Can also be changed at runtime with [MarketDataService.setTickInterval].
const int kTickIntervalMs = 500;

/// Tick-rate presets offered in the debug setting on the Market screen.
const List<int> kTickIntervalPresetsMs = [1000, 500, 200, 100];

/// Starting wallet balance in paise (₹10,00,000.00).
const int kInitialBalanceCents = 100000000;

/// The 10 stocks used throughout the app.
const List<String> kSymbols = [
  'RELIANCE',
  'TCS',
  'INFY',
  'HDFCBANK',
  'ICICIBANK',
  'SBIN',
  'ITC',
  'LT',
  'BHARTIARTL',
  'AXISBANK',
];

/// Starting prices in paise.
const Map<String, int> kStartPricesCents = {
  'RELIANCE': 285050,
  'TCS': 385075,
  'INFY': 162025,
  'HDFCBANK': 165000,
  'ICICIBANK': 112540,
  'SBIN': 78060,
  'ITC': 45530,
  'LT': 352090,
  'BHARTIARTL': 124515,
  'AXISBANK': 112080,
};

/// Display names for each symbol.
const Map<String, String> kCompanyNames = {
  'RELIANCE': 'Reliance Industries',
  'TCS': 'Tata Consultancy',
  'INFY': 'Infosys Limited',
  'HDFCBANK': 'HDFC Bank',
  'ICICIBANK': 'ICICI Bank',
  'SBIN': 'State Bank of India',
  'ITC': 'ITC Limited',
  'LT': 'Larsen & Toubro',
  'BHARTIARTL': 'Bharti Airtel',
  'AXISBANK': 'Axis Bank',
};
