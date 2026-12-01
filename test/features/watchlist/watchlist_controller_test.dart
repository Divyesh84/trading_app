import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

void main() {
  late InMemoryKeyValueStore storage;

  WatchlistController launch() =>
      WatchlistController(repository: WatchlistRepository(storage))..load();

  setUp(() => storage = InMemoryKeyValueStore());

  test('seeds two starter watchlists on first launch', () {
    final controller = launch();
    expect(controller.watchlists.map((w) => w.name), ['My Watchlist', 'Banks']);
    expect(controller.selected!.name, 'My Watchlist');
  });

  test('creates, renames and deletes watchlists', () {
    final controller = launch();
    final tech = controller.create('  Tech  ');
    expect(tech.name, 'Tech');
    expect(controller.selected!.id, tech.id, reason: 'a new list is selected');

    controller.rename(tech.id, 'Tech & IT');
    expect(controller.selected!.name, 'Tech & IT');

    controller.delete(tech.id);
    expect(controller.watchlists.map((w) => w.name), ['My Watchlist', 'Banks']);
    expect(controller.selected!.name, 'Banks', reason: 'the neighbour is selected');
  });

  test('validates watchlist names', () {
    final controller = launch();
    expect(controller.validateName('   '), isNotNull);
    expect(controller.validateName('banks'), isNotNull, reason: 'case-insensitive duplicate');
    expect(controller.validateName('x' * 25), isNotNull);
    expect(controller.validateName('Banks', excludingId: controller.watchlists[1].id), isNull);
    expect(() => controller.create(''), throwsA(isA<WatchlistException>()));
  });

  test('limits the number of watchlists', () {
    final controller = launch();
    for (var i = controller.watchlists.length; i < WatchlistController.maxWatchlists; i++) {
      controller.create('List $i');
    }
    expect(controller.canCreate, isFalse);
    expect(() => controller.create('One more'), throwsA(isA<WatchlistException>()));
  });

  test('deleting the last watchlist leaves nothing selected', () {
    final controller = launch();
    for (final list in List.of(controller.watchlists)) {
      controller.delete(list.id);
    }
    expect(controller.watchlists, isEmpty);
    expect(controller.selected, isNull);
  });

  test('reorders with onReorderItem index semantics', () {
    final controller = launch();
    final id = controller.selected!.id; // RELIANCE, TCS, INFY, HDFCBANK, ITC

    controller.reorder(id, 0, 2); // drag RELIANCE down to third place
    expect(controller.selected!.symbols, ['TCS', 'INFY', 'RELIANCE', 'HDFCBANK', 'ITC']);

    controller.reorder(id, 4, 0); // drag ITC to the top
    expect(controller.selected!.symbols, ['ITC', 'TCS', 'INFY', 'RELIANCE', 'HDFCBANK']);

    controller.reorder(id, 1, 4); // drag TCS to the very end
    expect(controller.selected!.symbols, ['ITC', 'INFY', 'RELIANCE', 'HDFCBANK', 'TCS']);
  });

  test('reorders the watchlists themselves and keeps the selection', () {
    final controller = launch();
    final mine = controller.watchlists[0];
    final banks = controller.watchlists[1];
    final tech = controller.create('Tech'); // selected: My, Banks, Tech

    controller.reorderWatchlists(2, 0);
    expect(controller.watchlists.map((w) => w.name), ['Tech', 'My Watchlist', 'Banks']);
    expect(controller.selected!.id, tech.id);

    controller.reorderWatchlists(0, 2);
    expect(controller.watchlists.map((w) => w.id), [mine.id, banks.id, tech.id]);

    controller.reorderWatchlists(5, 0); // out of range: ignored
    expect(controller.watchlists.map((w) => w.id), [mine.id, banks.id, tech.id]);
  });

  test('watchlist order persists across restarts', () async {
    final first = launch();
    first.reorderWatchlists(1, 0);
    await first.flushPendingSaves();

    expect(launch().watchlists.map((w) => w.name), ['Banks', 'My Watchlist']);
  });

  test('setSymbols keeps existing order, appends new and drops unticked', () {
    final controller = launch();
    final id = controller.selected!.id;
    controller.setSymbols(id, {'ITC', 'TCS', 'SBIN', 'RELIANCE'});
    expect(controller.selected!.symbols, ['RELIANCE', 'TCS', 'ITC', 'SBIN']);
  });

  test('remove and undo restore the original position', () {
    final controller = launch();
    final id = controller.selected!.id;
    controller.removeSymbol(id, 'INFY');
    expect(controller.selected!.contains('INFY'), isFalse);
    controller.insertSymbol(id, 'INFY', 2);
    expect(controller.selected!.symbols, ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC']);
  });

  test('ignores unknown and duplicate symbols', () {
    final controller = launch();
    final id = controller.selected!.id;
    controller.addSymbol(id, 'NOTASTOCK');
    controller.addSymbol(id, 'TCS');
    expect(controller.selected!.symbols, hasLength(5));
  });

  test('persists across restarts, including removals and order', () async {
    final first = launch();
    final banks = first.watchlists[1];
    first.reorder(banks.id, 3, 0);
    first.removeSymbol(banks.id, 'SBIN');
    first.create('Empty');
    first.select(banks.id);
    await first.flushPendingSaves();

    final restarted = launch();
    expect(restarted.watchlists.map((w) => w.name), ['My Watchlist', 'Banks', 'Empty']);
    expect(restarted.selected!.name, 'Banks');
    expect(restarted.selected!.symbols, ['AXISBANK', 'HDFCBANK', 'ICICIBANK']);
    expect(restarted.watchlists[2].symbols, isEmpty);
  });

  test('recovers from a corrupt save by starting fresh', () {
    storage = InMemoryKeyValueStore({WatchlistRepository.storageKey: '{not json'});
    final controller = launch();
    expect(controller.watchlists, hasLength(2));
  });

  test('keeps working in memory when saving fails', () async {
    final controller = launch();
    await controller.flushPendingSaves();
    storage.failWrites = true;
    controller.create('Offline');
    await controller.flushPendingSaves();
    expect(controller.watchlists.last.name, 'Offline');
  });
}
