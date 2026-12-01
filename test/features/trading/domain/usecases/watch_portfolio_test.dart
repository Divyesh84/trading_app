import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/watch_portfolio.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

void main() {
  test("follows the repository's changes", () {
    final repository = MockPortfolioRepository();
    when(() => repository.watchPortfolio()).thenAnswer((_) => Stream.fromIterable([tradedPortfolio, Portfolio.initial()]));

    expect(
      WatchPortfolio(portfolioRepository: repository)(const NoParams()),
      emitsInOrder([tradedPortfolio, Portfolio.initial()]),
    );
  });
}
