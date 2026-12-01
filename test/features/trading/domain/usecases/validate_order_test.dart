import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/usecases/validate_order.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

void main() {
  late MockPortfolioRepository portfolioRepository;
  late MockMarketRepository marketRepository;
  late ValidateOrder useCase;

  setUp(() {
    portfolioRepository = MockPortfolioRepository();
    marketRepository = MockMarketRepository();
    when(() => portfolioRepository.portfolio).thenReturn(tradedPortfolio); // 6 TCS
    when(() => marketRepository.feedStatus).thenReturn(const FeedStatus(isRunning: true, stockCount: 15));
    useCase = ValidateOrder(portfolioRepository: portfolioRepository, marketRepository: marketRepository);
  });

  ValidateOrderParam sell(int quantity) =>
      ValidateOrderParam(symbol: 'TCS', side: OrderSide.sell, quantity: quantity, price: rs('3150.00'));

  test('accepts an order that would fill', () {
    expect(useCase(sell(6)), const Right<Failure, Unit>(unit));
  });

  test('rejects an order that breaks a rule', () {
    expect(useCase(sell(7)), const Left<Failure, Unit>(InsufficientHoldings(symbol: 'TCS', requested: 7, held: 6)));
  });

  test('rejects every order while the feed is paused', () {
    when(() => marketRepository.feedStatus).thenReturn(const FeedStatus(isRunning: false, stockCount: 15));

    expect(useCase(sell(1)), const Left<Failure, Unit>(FeedUnavailable()));
  });

  test('params are equal by value', () {
    expect(sell(1), sell(1));
    expect(sell(1), isNot(sell(2)));
  });
}
