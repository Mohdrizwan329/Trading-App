import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/services/watchlist_service.dart';

Future<WatchlistService> loaded() async {
  final s = WatchlistService();
  await s.load();
  return s;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('first launch seeds one default watchlist', () async {
    final s = await loaded();
    expect(s.lists, hasLength(1));
    expect(s.lists.single.symbols, hasLength(10));
  });

  test('create, rename, add, reorder and remove persist across restart',
      () async {
    final s = await loaded();
    final wl = await s.create('Banks');
    await s.addSymbol(wl.id, 'SBIN');
    await s.addSymbol(wl.id, 'AXISBANK');
    await s.addSymbol(wl.id, 'HDFCBANK');
    await s.reorder(wl.id, 2, 0); // HDFCBANK to the top
    await s.removeSymbol(wl.id, 'SBIN');
    await s.rename(wl.id, 'Private Banks');

    final restarted = await loaded();
    final restored = restarted.getById(wl.id)!;
    expect(restored.name, 'Private Banks');
    expect(restored.symbols, ['HDFCBANK', 'AXISBANK']);
  });

  test('reorder moving down uses ReorderableListView index semantics',
      () async {
    final s = await loaded();
    final wl = await s.create('X');
    for (final sym in ['TCS', 'INFY', 'ITC']) {
      await s.addSymbol(wl.id, sym);
    }
    await s.reorder(wl.id, 0, 3); // drag TCS below ITC
    expect(s.getById(wl.id)!.symbols, ['INFY', 'ITC', 'TCS']);
  });

  test('adding the same stock twice is ignored', () async {
    final s = await loaded();
    final wl = await s.create('X');
    await s.addSymbol(wl.id, 'TCS');
    await s.addSymbol(wl.id, 'TCS');
    expect(s.getById(wl.id)!.symbols, ['TCS']);
  });

  test('deleting every list stays deleted after restart', () async {
    final s = await loaded();
    for (final w in List.of(s.lists)) {
      await s.delete(w.id);
    }
    final restarted = await loaded();
    expect(restarted.lists, isEmpty);
  });

  test('rejects empty and duplicate names', () async {
    final s = await loaded();
    await s.create('Tech');
    expect(s.validateName('   '), isNotNull);
    expect(s.validateName('tech'), isNotNull);
    expect(() => s.create('Tech'), throwsArgumentError);
  });
}
