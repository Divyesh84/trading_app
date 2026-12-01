import 'package:dartz/dartz.dart' show Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/usecases/get_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watch_watchlists.dart';

import '../../../../support/mocks.dart';
import '../../../../support/watchlist_fixtures.dart';

void main() {
  final repository = MockWatchlistRepository();

  test('GetWatchlists returns the current lists', () {
    when(() => repository.watchlists).thenReturn(starter);

    expect(GetWatchlists(watchlistRepository: repository)(const NoParams()), Right<Failure, WatchlistCollection>(starter));
  });

  test('WatchWatchlists forwards the repository stream', () {
    when(repository.watchWatchlists).thenAnswer((_) => Stream.value(starter));

    expect(WatchWatchlists(watchlistRepository: repository)(const NoParams()), emits(starter));
  });
}
