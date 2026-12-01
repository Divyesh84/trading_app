import 'package:dartz/dartz.dart' show Left, Right, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/select_watchlist.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late SelectWatchlist useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = SelectWatchlist(watchlistRepository: repository);
  });

  test('saves the changed list', () {
    expect(useCase(SelectWatchlistParam(banks.id)), const Right(unit));
    verify(() => repository.save(starter.withSelected(banks.id))).called(1);
  });

  test('fails for a list that no longer exists', () {
    expect(useCase(const SelectWatchlistParam('gone')), const Left(WatchlistNotFound('gone')));
    verifyNever(() => repository.save(any()));
  });

  test('selecting the open list saves nothing', () {
    expect(useCase(SelectWatchlistParam(mine.id)), const Right(unit));
    verifyNever(() => repository.save(any()));
  });
}
