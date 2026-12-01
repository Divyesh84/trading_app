import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/delete_watchlist.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late DeleteWatchlist useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = DeleteWatchlist(watchlistRepository: repository);
  });

  test('saves the changed list', () {
    expect(useCase(DeleteWatchlistParam(banks.id)), const Right<Failure, Unit>(unit));
    verify(() => repository.save(starter.without(banks.id))).called(1);
  });

  test('fails for a list that no longer exists', () {
    expect(useCase(const DeleteWatchlistParam('gone')), const Left<Failure, Unit>(WatchlistNotFound('gone')));
    verifyNever(() => repository.save(any()));
  });
}
