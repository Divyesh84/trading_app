import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/remove_stock_from_watchlist.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late RemoveStockFromWatchlist useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = RemoveStockFromWatchlist(watchlistRepository: repository);
  });

  test('saves the changed list', () {
    expect(useCase(RemoveStockFromWatchlistParam(mine.id, 'INFY')), const Right<Failure, Unit>(unit));
    verify(() => repository.save(starter.withReplaced(mine.withoutStock('INFY')))).called(1);
  });

  test('fails for a list that no longer exists', () {
    expect(useCase(const RemoveStockFromWatchlistParam('gone', 'INFY')), const Left<Failure, Unit>(WatchlistNotFound('gone')));
    verifyNever(() => repository.save(any()));
  });
}
