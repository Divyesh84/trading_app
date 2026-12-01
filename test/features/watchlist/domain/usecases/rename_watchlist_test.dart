import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/rename_watchlist.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late RenameWatchlist useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = RenameWatchlist(watchlistRepository: repository);
  });

  test('saves the changed list', () {
    expect(useCase(RenameWatchlistParam(banks.id, '  Private Banks ')), const Right<Failure, Unit>(unit));
    verify(() => repository.save(starter.withReplaced(banks.renamed('Private Banks')))).called(1);
  });

  test('fails for a list that no longer exists', () {
    expect(useCase(const RenameWatchlistParam('gone', 'Anything')), const Left<Failure, Unit>(WatchlistNotFound('gone')));
    verifyNever(() => repository.save(any()));
  });

  test('rejects a name another list already has', () {
    expect(useCase(RenameWatchlistParam(banks.id, 'my watchlist')), const Left<Failure, Unit>(DuplicateWatchlistName('my watchlist')));
    verifyNever(() => repository.save(any()));
  });
}
