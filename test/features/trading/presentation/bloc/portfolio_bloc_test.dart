import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/presentation/bloc/portfolio_bloc.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

void main() {
  late MockGetPortfolio getPortfolio;
  late MockWatchPortfolio watchPortfolio;

  PortfolioBloc build() => PortfolioBloc(getPortfolio: getPortfolio, watchPortfolio: watchPortfolio);

  setUp(() {
    getPortfolio = MockGetPortfolio();
    watchPortfolio = MockWatchPortfolio();
    when(() => getPortfolio(const NoParams())).thenReturn(Right(Portfolio.initial()));
    when(() => watchPortfolio(const NoParams())).thenAnswer((_) => const Stream.empty());
  });

  test('starts with the saved portfolio', () {
    expect(build().state, Portfolio.initial());
  });

  blocTest<PortfolioBloc, Portfolio>(
    'catches up, then follows every change',
    setUp: () {
      // The constructor sees the starting wallet; by the time the bloc
      // subscribes, the first trade has been saved.
      var reads = 0;
      when(() => getPortfolio(const NoParams()))
          .thenAnswer((_) => Right(reads++ == 0 ? Portfolio.initial() : tradedPortfolio));
      when(() => watchPortfolio(const NoParams()))
          .thenAnswer((_) => Stream.fromIterable([Portfolio.initial(), tradedPortfolio]));
    },
    build: build,
    act: (bloc) => bloc.add(const WatchPortfolioEvent()),
    expect: () => [tradedPortfolio, Portfolio.initial(), tradedPortfolio],
  );
}
