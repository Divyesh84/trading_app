import 'package:dartz/dartz.dart' show Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/get_portfolio.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

void main() {
  test('returns the current portfolio', () {
    final repository = MockPortfolioRepository();
    when(() => repository.portfolio).thenReturn(tradedPortfolio);

    expect(GetPortfolio(portfolioRepository: repository)(const NoParams()), Right<Failure, Portfolio>(tradedPortfolio));
  });
}
