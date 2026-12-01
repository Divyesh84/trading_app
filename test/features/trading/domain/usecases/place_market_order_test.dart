import 'package:dartz/dartz.dart' show Either, Left, Right, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/error/storage_failure.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/failures/market_failure.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

void main() {
  setUpAll(() => registerFallbackValue(Portfolio.initial()));

  late MockPortfolioRepository portfolioRepository;
  late MockMarketRepository marketRepository;
  late MockIdGenerator idGenerator;
  late PlaceMarketOrder useCase;
  late Portfolio saved;
  final now = DateTime(2026, 12, 1, 10, 15);

  setUp(() {
    portfolioRepository = MockPortfolioRepository();
    marketRepository = MockMarketRepository();
    idGenerator = MockIdGenerator();
    saved = Portfolio.initial();

    // A repository that keeps what it saves, like the real one.
    when(() => portfolioRepository.portfolio).thenAnswer((_) => saved);
    when(() => portfolioRepository.save(any())).thenAnswer((invocation) async {
      await Future<void>.delayed(Duration.zero); // a real write takes time
      saved = invocation.positionalArguments.single as Portfolio;
      return const Right(unit);
    });
    when(() => marketRepository.feedStatus).thenReturn(const FeedStatus(isRunning: true, stockCount: 15));
    when(() => marketRepository.latestQuote('TCS')).thenReturn(Right(quoteAt('TCS', '4000.00')));
    when(() => marketRepository.latestQuote('NOPE')).thenReturn(const Left(UnknownStockFailure('NOPE')));
    when(() => idGenerator.next('ORD')).thenReturn('ORD-1');

    useCase = PlaceMarketOrder(
      portfolioRepository: portfolioRepository,
      marketRepository: marketRepository,
      idGenerator: idGenerator,
      clock: () => now,
    );
  });

  PlaceMarketOrderParam buy(int quantity, [String symbol = 'TCS']) =>
      PlaceMarketOrderParam(symbol: symbol, side: OrderSide.buy, quantity: quantity);

  test('fills at the latest price, saves, and returns the order', () async {
    final result = await useCase(buy(4));

    final order = Order(
      id: 'ORD-1',
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 4,
      price: rs('4000.00'),
      placedAt: now,
    );
    expect(result, Right<Failure, Order>(order));
    expect(saved.cash, Portfolio.initialCash - rs('16000.00'));
    expect(saved.holdings['TCS']!.quantity, 4);
    expect(saved.orders, [order]);
  });

  test('fails for a stock the market does not list', () async {
    expect(await useCase(buy(1, 'NOPE')), const Left<Failure, Order>(UnknownStockFailure('NOPE')));
    verifyNever(() => portfolioRepository.save(any()));
  });

  test('refuses orders while the feed is paused', () async {
    when(() => marketRepository.feedStatus).thenReturn(const FeedStatus(isRunning: false, stockCount: 15));

    expect(await useCase(buy(1)), const Left<Failure, Order>(FeedUnavailable()));
    verifyNever(() => portfolioRepository.save(any()));
  });

  test('returns the rule an order breaks', () async {
    final result = await useCase(const PlaceMarketOrderParam(symbol: 'TCS', side: OrderSide.sell, quantity: 1));

    expect(result, const Left<Failure, Order>(InsufficientHoldings(symbol: 'TCS', requested: 1, held: 0)));
    verifyNever(() => portfolioRepository.save(any()));
  });

  test('does not place an order that could not be saved', () async {
    when(() => portfolioRepository.save(any())).thenAnswer((_) async => const Left(StorageFailure()));

    expect(await useCase(buy(1)), const Left<Failure, Order>(OrderNotSaved()));
    expect(saved, Portfolio.initial());
  });

  test('reports any other save failure as a generic one', () async {
    when(() => portfolioRepository.save(any())).thenAnswer((_) async => const Left(GenericFailure()));

    expect(
      await useCase(buy(1)),
      const Left<Failure, Order>(GenericFailure('Something went wrong. The order was not placed.')),
    );
  });

  test('processes concurrent orders one at a time against fresh state', () async {
    // ₹10,00,000 covers two lots of 100 TCS at 4,000 (₹4,00,000 each), but
    // not a third. Sent together, exactly one must be rejected.
    final results = await Future.wait<Either<Failure, Order>>([for (var i = 0; i < 3; i++) useCase(buy(100))]);

    expect(results.where((result) => result.isRight()), hasLength(2));
    expect(
      results.where((result) => result.isLeft()).single,
      Left<Failure, Order>(InsufficientFunds(orderValue: rs('400000.00'), available: rs('200000.00'))),
    );
    expect(saved.holdings['TCS']!.quantity, 200);
    expect(saved.cash, rs('200000.00'));
  });

  test('params are equal by value', () {
    expect(buy(1), buy(1));
    expect(buy(1), isNot(buy(2)));
  });
}
