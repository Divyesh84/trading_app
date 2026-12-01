import 'package:dartz/dartz.dart' show Left, Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/usecases/create_watchlist.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(WatchlistCollection.empty));

  late MockWatchlistRepository repository;
  late MockIdGenerator ids;
  late CreateWatchlist useCase;

  setUp(() {
    repository = MockWatchlistRepository();
    ids = MockIdGenerator();
    when(() => repository.watchlists).thenReturn(starter);
    when(() => ids.next('WL')).thenReturn('WL-3');
    useCase = CreateWatchlist(watchlistRepository: repository, idGenerator: ids);
  });

  test('creates an empty list with a trimmed name and opens it', () {
    final created = Watchlist(id: 'WL-3', name: 'Tech', symbols: const []);

    expect(useCase(const CreateWatchlistParam('  Tech ')), Right<Failure, Watchlist>(created));
    verify(() => repository.save(starter.withAdded(created))).called(1);
  });

  test('rejects an invalid name', () {
    expect(useCase(const CreateWatchlistParam('')), const Left<Failure, Watchlist>(EmptyWatchlistName()));
    verifyNever(() => repository.save(any()));
  });

  test('refuses once the limit is reached', () {
    final full = WatchlistCollection(
      watchlists: [
        for (var i = 0; i < WatchlistCollection.maxWatchlists; i++) Watchlist(id: 'id-$i', name: 'List $i', symbols: const []),
      ],
    );
    when(() => repository.watchlists).thenReturn(full);

    expect(useCase(const CreateWatchlistParam('One more')), const Left<Failure, Watchlist>(WatchlistLimitReached(10)));
    verifyNever(() => repository.save(any()));
  });

  test('params compare by name', () {
    expect(const CreateWatchlistParam('A'), const CreateWatchlistParam('A'));
  });
}
