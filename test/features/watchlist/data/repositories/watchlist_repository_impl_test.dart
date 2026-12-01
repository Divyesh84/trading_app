import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/features/watchlist/data/datasource/watchlist_local_datasource_impl.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

void main() {
  late InMemoryKeyValueStore storage;

  WatchlistRepositoryImpl launch() => WatchlistRepositoryImpl(
        localDataSource: WatchlistLocalDataSourceImpl(store: storage),
        idGenerator: IdGenerator(),
      );

  setUp(() => storage = InMemoryKeyValueStore());

  test('creates and saves the starter lists on first launch', () async {
    final repository = launch();

    expect(repository.watchlists.watchlists.map((w) => w.name), ['My Watchlist', 'Banks']);
    expect(repository.watchlists.selected!.name, 'My Watchlist');
    await repository.flushPendingSaves();
    expect(storage.snapshot, contains(WatchlistLocalDataSourceImpl.storageKey));
  });

  test('publishes each change straight away', () {
    final repository = launch();
    final changes = <WatchlistCollection>[];
    repository.watchWatchlists().listen(changes.add);

    final next = repository.watchlists.withSelected(repository.watchlists.watchlists[1].id);
    repository.save(next);

    expect(repository.watchlists, next);
    expect(changes, [next]);
  });

  test('restores lists, order, contents and selection after a restart', () async {
    final first = launch();
    final banks = first.watchlists.watchlists[1];
    first.save(
      first.watchlists
          .withReplaced(banks.withStockMoved(3, 0).withoutStock('SBIN'))
          .withAdded(Watchlist(id: 'WL-X', name: 'Empty', symbols: const []))
          .withSelected(banks.id)
          .withListMoved(1, 0),
    );
    await first.flushPendingSaves();

    final restarted = launch().watchlists;
    expect(restarted.watchlists.map((w) => w.name), ['Banks', 'My Watchlist', 'Empty']);
    expect(restarted.selected!.name, 'Banks');
    expect(restarted.selected!.symbols, ['AXISBANK', 'HDFCBANK', 'ICICIBANK']);
    expect(restarted.watchlists[2].symbols, isEmpty);
  });

  test('starts fresh from an unreadable save', () {
    storage = InMemoryKeyValueStore({WatchlistLocalDataSourceImpl.storageKey: '{not json'});

    expect(launch().watchlists.watchlists, hasLength(2));
  });

  test('keeps working in memory when saving fails', () async {
    final repository = launch();
    await repository.flushPendingSaves();
    storage.failWrites = true;

    final next = repository.watchlists.withAdded(Watchlist(id: 'WL-X', name: 'Offline', symbols: const []));
    repository.save(next);
    await repository.flushPendingSaves();

    expect(repository.watchlists.watchlists.last.name, 'Offline');
  });

  test('stops publishing once disposed', () async {
    final repository = launch();
    await repository.dispose();

    expect(() => repository.save(WatchlistCollection.empty), returnsNormally);
  });
}
