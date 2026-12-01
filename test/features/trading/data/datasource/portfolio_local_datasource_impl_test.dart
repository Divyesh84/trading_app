import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource_impl.dart';
import 'package:trading_app/features/trading/data/models/portfolio_model.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  late InMemoryKeyValueStore store;
  late PortfolioLocalDataSourceImpl dataSource;

  setUp(() {
    store = InMemoryKeyValueStore();
    dataSource = PortfolioLocalDataSourceImpl(store: store);
  });

  test('has nothing on first launch', () {
    expect(dataSource.load(), isNull);
  });

  test('loads what it saved, from one key', () async {
    await dataSource.save(PortfolioModel.fromEntity(tradedPortfolio));

    expect(store.snapshot.keys, [PortfolioLocalDataSourceImpl.storageKey]);
    expect(dataSource.load()!.toEntity(), tradedPortfolio);
  });

  test('moves an unreadable save aside instead of crashing', () async {
    store = InMemoryKeyValueStore({PortfolioLocalDataSourceImpl.storageKey: '{not json'});
    dataSource = PortfolioLocalDataSourceImpl(store: store);

    expect(dataSource.load(), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(store.snapshot['${PortfolioLocalDataSourceImpl.storageKey}.corrupt'], '{not json');
  });

  test('a failed write throws a StorageException', () {
    store.failWrites = true;

    expect(dataSource.save(PortfolioModel.fromEntity(tradedPortfolio)), throwsA(isA<StorageException>()));
  });
}
