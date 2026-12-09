import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/holding.dart';
import '../models/order.dart';
import '../models/watchlist.dart';
import '../utils/constants.dart';
import '../utils/decimal.dart';

/// Reads and writes app state to SharedPreferences as JSON.
/// Money is stored as integer paise so restored values are exact.
class PersistenceService {
  static const _keyWatchlists = 'watchlists';
  static const _keyHoldings = 'holdings';
  static const _keyOrders = 'orders';
  static const _keyBalanceCents = 'balance_cents';
  static const _keyBalanceLegacy = 'balance';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Default list created on first launch only.
  static List<Watchlist> defaultWatchlists() => [
    Watchlist(
      name: 'My Watchlist',
      symbols: List.of(kSymbols), // all 10 stocks on the home screen
    ),
  ];

  // ── Watchlists ──────────────────────────────────────────────

  /// Returns the saved watchlists. Seeds a default list only on first launch
  /// (nothing saved yet), so a user who deleted every list keeps zero lists.
  Future<List<Watchlist>> loadWatchlists() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_keyWatchlists);
    if (raw == null) {
      final seeded = defaultWatchlists();
      await saveWatchlists(seeded);
      return seeded;
    }
    return _decodeList(
      raw,
      Watchlist.fromJson,
      'watchlists',
    ).map(_dropUnknownSymbols).toList();
  }

  Watchlist _dropUnknownSymbols(Watchlist w) {
    final valid = w.symbols.where(kSymbols.contains).toSet().toList();
    return valid.length == w.symbols.length ? w : w.copyWith(symbols: valid);
  }

  Future<void> saveWatchlists(List<Watchlist> lists) =>
      _saveList(_keyWatchlists, lists.map((e) => e.toJson()));

  // ── Holdings ────────────────────────────────────────────────

  Future<List<Holding>> loadHoldings() async {
    final raw = (await _prefs).getString(_keyHoldings);
    if (raw == null) return [];
    return _decodeList(
      raw,
      Holding.fromJson,
      'holdings',
    ).where((h) => h.quantity > 0 && kSymbols.contains(h.symbol)).toList();
  }

  Future<void> saveHoldings(List<Holding> holdings) =>
      _saveList(_keyHoldings, holdings.map((e) => e.toJson()));

  // ── Orders ──────────────────────────────────────────────────

  Future<List<Order>> loadOrders() async {
    final raw = (await _prefs).getString(_keyOrders);
    if (raw == null) return [];
    return _decodeList(raw, Order.fromJson, 'orders');
  }

  Future<void> saveOrders(List<Order> orders) =>
      _saveList(_keyOrders, orders.map((e) => e.toJson()));

  // ── Balance ─────────────────────────────────────────────────

  Future<Money> loadBalance() async {
    final prefs = await _prefs;
    final cents = prefs.getInt(_keyBalanceCents);
    if (cents != null) return Money.fromCents(cents);
    final legacy = prefs.getDouble(_keyBalanceLegacy);
    if (legacy != null) return Money.fromDouble(legacy);
    return const Money.fromCents(kInitialBalanceCents);
  }

  Future<void> saveBalance(Money balance) async {
    final prefs = await _prefs;
    await prefs.setInt(_keyBalanceCents, balance.cents);
    await prefs.remove(_keyBalanceLegacy);
  }

  // ── Helpers ─────────────────────────────────────────────────

  Future<void> _saveList(
    String key,
    Iterable<Map<String, dynamic>> items,
  ) async {
    await (await _prefs).setString(key, jsonEncode(items.toList()));
  }

  /// Decodes a JSON list item by item. A corrupt item is skipped instead of
  /// throwing away everything else that was saved.
  List<T> _decodeList<T>(
    String raw,
    T Function(Map<String, dynamic>) fromJson,
    String label,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (e) {
      debugPrint('Persistence: could not parse $label: $e');
      return [];
    }
    if (decoded is! List) return [];
    final result = <T>[];
    for (final item in decoded) {
      try {
        result.add(fromJson(item as Map<String, dynamic>));
      } catch (e) {
        debugPrint('Persistence: skipped a corrupt $label entry: $e');
      }
    }
    return result;
  }
}
