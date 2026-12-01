import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/error/storage_failure.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource_impl.dart';
import 'package:trading_app/features/trading/data/models/portfolio_model.dart';
import 'package:trading_app/features/trading/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

void main() {
  late InMemoryKeyValueStore storage;

  PortfolioRepositoryImpl launch() =>
      PortfolioRepositoryImpl(localDataSource: PortfolioLocalDataSourceImpl(store: storage));

  setUp(() => storage = InMemoryKeyValueStore());

  test('starts with the initial wallet on first launch', () {
    expect(launch().portfolio, Portfolio.initial());
  });

  test('saves, then makes the portfolio current and publishes it', () async {
    final repository = launch();
    final changes = <Portfolio>[];
    repository.watchPortfolio().listen(changes.add);

    expect(await repository.save(tradedPortfolio), const Right<Failure, Unit>(unit));

    expect(repository.portfolio, tradedPortfolio);
    expect(changes, [tradedPortfolio]);
    expect(storage.snapshot, contains(PortfolioLocalDataSourceImpl.storageKey));
  });

  test('wallet, holdings and orders persist across restarts', () async {
    await launch().save(tradedPortfolio);

    expect(launch().portfolio, tradedPortfolio);
  });

  test('a portfolio that could not be stored is not applied', () async {
    final repository = launch();
    final changes = <Portfolio>[];
    repository.watchPortfolio().listen(changes.add);
    storage.failWrites = true;

    expect(await repository.save(tradedPortfolio), const Left<Failure, Unit>(StorageFailure()));

    expect(repository.portfolio, Portfolio.initial());
    expect(changes, isEmpty);
  });

  test('an unexpected error while saving is reported, not thrown', () async {
    registerFallbackValue(PortfolioModel.fromEntity(Portfolio.initial()));
    final dataSource = MockPortfolioLocalDataSource();
    when(dataSource.load).thenReturn(null);
    when(() => dataSource.save(any())).thenThrow(StateError('disk on fire'));
    final repository = PortfolioRepositoryImpl(localDataSource: dataSource);

    expect(await repository.save(tradedPortfolio), const Left<Failure, Unit>(GenericFailure()));
    expect(repository.portfolio, Portfolio.initial());
  });

  test('dispose ends the stream', () async {
    final repository = launch();
    final done = expectLater(repository.watchPortfolio(), emitsDone);

    await repository.dispose();
    await done;
  });
}
