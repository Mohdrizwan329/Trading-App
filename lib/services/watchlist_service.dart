import 'package:flutter/foundation.dart';

import '../models/watchlist.dart';
import 'persistence_service.dart';

/// Watchlists and their ordered symbols. Every change is saved immediately.
class WatchlistService extends ChangeNotifier {
  WatchlistService({PersistenceService? persistence})
    : _persist = persistence ?? PersistenceService();

  static const int maxNameLength = 30;

  final PersistenceService _persist;
  List<Watchlist> _lists = [];
  bool _loaded = false;

  List<Watchlist> get lists => List.unmodifiable(_lists);
  bool get isLoaded => _loaded;

  Future<void> load() async {
    _lists = await _persist.loadWatchlists();
    _loaded = true;
    notifyListeners();
  }

  /// Returns an error message for an invalid name, or null if it is fine.
  String? validateName(String name, {String? exceptId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Name cannot be empty';
    if (trimmed.length > maxNameLength) {
      return 'Name must be at most $maxNameLength characters';
    }
    final taken = _lists.any(
      (w) => w.id != exceptId && w.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (taken) return 'A watchlist with this name already exists';
    return null;
  }

  /// Creates a list and returns it. Throws [ArgumentError] if the name is invalid.
  Future<Watchlist> create(String name) async {
    final error = validateName(name);
    if (error != null) throw ArgumentError(error);
    final list = Watchlist(name: name.trim());
    _lists = [..._lists, list];
    await _commit();
    return list;
  }

  Future<void> rename(String id, String newName) async {
    final error = validateName(newName, exceptId: id);
    if (error != null) throw ArgumentError(error);
    await _update(id, (w) => w.copyWith(name: newName.trim()));
  }

  Future<void> delete(String id) async {
    _lists = _lists.where((w) => w.id != id).toList();
    await _commit();
  }

  Future<void> addSymbol(String id, String symbol) => _update(id, (w) {
    if (w.symbols.contains(symbol)) return w;
    return w.copyWith(symbols: [...w.symbols, symbol]);
  });

  Future<void> removeSymbol(String id, String symbol) => _update(
    id,
    (w) => w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList()),
  );

  /// Moves a symbol, using [ReorderableListView.onReorder] index semantics.
  Future<void> reorder(String id, int oldIndex, int newIndex) =>
      _update(id, (w) {
        final symbols = List<String>.from(w.symbols);
        if (oldIndex < 0 || oldIndex >= symbols.length) return w;
        if (newIndex > oldIndex) newIndex -= 1;
        final item = symbols.removeAt(oldIndex);
        symbols.insert(newIndex.clamp(0, symbols.length), item);
        return w.copyWith(symbols: symbols);
      });

  Watchlist? getById(String id) {
    for (final w in _lists) {
      if (w.id == id) return w;
    }
    return null;
  }

  Future<void> _update(String id, Watchlist Function(Watchlist) change) async {
    final idx = _lists.indexWhere((w) => w.id == id);
    if (idx < 0) return;
    final updated = change(_lists[idx]);
    if (identical(updated, _lists[idx])) return;
    _lists = List.of(_lists)..[idx] = updated;
    await _commit();
  }

  /// Notifies first so the UI updates instantly, then saves.
  Future<void> _commit() async {
    notifyListeners();
    await _persist.saveWatchlists(_lists);
  }
}
