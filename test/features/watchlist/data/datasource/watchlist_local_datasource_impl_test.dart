import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/watchlist/data/datasource/watchlist_local_datasource_impl.dart';
import 'package:trading_app/features/watchlist/data/models/watchlist_model.dart';

import '../../../../support/watchlist_fixtures.dart';

void main() {
  late InMemoryKeyValueStore store;
  late WatchlistLocalDataSourceImpl dataSource;

  setUp(() {
    store = InMemoryKeyValueStore();
    dataSource = WatchlistLocalDataSourceImpl(store: store);
  });

  test('has nothing on first launch', () {
    expect(dataSource.load(), isNull);
  });

  test('loads what it saved', () async {
    await dataSource.save(WatchlistCollectionModel.fromEntity(starter));

    expect(dataSource.load()!.toEntity(), starter);
  });

  test('moves an unreadable save aside instead of crashing', () async {
    store = InMemoryKeyValueStore({WatchlistLocalDataSourceImpl.storageKey: '{not json'});
    dataSource = WatchlistLocalDataSourceImpl(store: store);

    expect(dataSource.load(), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(store.snapshot['${WatchlistLocalDataSourceImpl.storageKey}.corrupt'], '{not json');
  });

  test('reports a failed write', () {
    store.failWrites = true;

    expect(
      dataSource.save(WatchlistCollectionModel.fromEntity(starter)),
      throwsA(isA<StorageException>()),
    );
  });
}
