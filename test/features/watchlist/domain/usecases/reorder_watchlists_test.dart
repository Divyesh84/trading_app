import 'package:dartz/dartz.dart' show Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlists.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late ReorderWatchlists useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    when(() => repository.watchlists).thenReturn(starter);
    useCase = ReorderWatchlists(watchlistRepository: repository);
  });

  test('saves the new order', () {
    expect(useCase(const ReorderWatchlistsParam(1, 0)), const Right<Failure, Unit>(unit));
    verify(() => repository.save(starter.withListMoved(1, 0))).called(1);
  });

  test('a move that changes nothing saves nothing', () {
    expect(useCase(const ReorderWatchlistsParam(5, 0)), const Right<Failure, Unit>(unit));
    verifyNever(() => repository.save(any()));
  });
}
