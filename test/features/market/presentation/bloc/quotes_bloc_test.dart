import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/presentation/bloc/quotes_bloc.dart';

import '../../../../support/mocks.dart';

MarketSnapshot revision(int n) => MarketSnapshot(quotes: const {}, revision: n, ticksReceived: n);

void main() {
  late MockGetMarketSnapshot getMarketSnapshot;
  late MockWatchQuotes watchQuotes;

  QuotesBloc build() => QuotesBloc(getMarketSnapshot: getMarketSnapshot, watchQuotes: watchQuotes);

  setUp(() {
    getMarketSnapshot = MockGetMarketSnapshot();
    watchQuotes = MockWatchQuotes();
    when(() => getMarketSnapshot(const NoParams())).thenReturn(Right(revision(0)));
    when(() => watchQuotes(const NoParams())).thenAnswer((_) => const Stream.empty());
  });

  test('starts with the snapshot on screen', () {
    expect(build().state, revision(0));
  });

  blocTest<QuotesBloc, MarketSnapshot>(
    'catches up, then follows every published snapshot',
    setUp: () {
      // The first read (constructor) sees revision 0; by the time the bloc
      // subscribes, revision 1 has been published.
      var reads = 0;
      when(() => getMarketSnapshot(const NoParams())).thenAnswer((_) => Right(revision(reads++ == 0 ? 0 : 1)));
      when(() => watchQuotes(const NoParams())).thenAnswer((_) => Stream.fromIterable([revision(2), revision(3)]));
    },
    build: build,
    act: (bloc) => bloc.add(const WatchQuotesEvent()),
    expect: () => [revision(1), revision(2), revision(3)],
  );
}
