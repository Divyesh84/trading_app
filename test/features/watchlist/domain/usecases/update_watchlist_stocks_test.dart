import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/update_watchlist_stocks.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late UpdateWatchlistStocks useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = UpdateWatchlistStocks(watchlistRepository: repository);
  });

  test('saves the changed list', () {
    expect(useCase(UpdateWatchlistStocksParam(banks.id, const {'SBIN', 'TCS'})), const Right<Failure, Unit>(unit));
    verify(() => repository.save(starter.withReplaced(banks.withStocks(const {'SBIN', 'TCS'})))).called(1);
  });

  test('fails for a list that no longer exists', () {
    expect(useCase(const UpdateWatchlistStocksParam('gone', {'TCS'})), const Left<Failure, Unit>(WatchlistNotFound('gone')));
    verifyNever(() => repository.save(any()));
  });
}
