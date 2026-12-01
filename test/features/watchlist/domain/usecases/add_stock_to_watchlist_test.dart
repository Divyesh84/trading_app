import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/add_stock_to_watchlist.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late AddStockToWatchlist useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = AddStockToWatchlist(watchlistRepository: repository);
  });

  test('saves the changed list', () {
    expect(useCase(AddStockToWatchlistParam(mine.id, 'SBIN', index: 1)), const Right<Failure, Unit>(unit));
    verify(() => repository.save(starter.withReplaced(mine.withStock('SBIN', index: 1)))).called(1);
  });

  test('fails for a list that no longer exists', () {
    expect(useCase(const AddStockToWatchlistParam('gone', 'SBIN')), const Left<Failure, Unit>(WatchlistNotFound('gone')));
    verifyNever(() => repository.save(any()));
  });
}
