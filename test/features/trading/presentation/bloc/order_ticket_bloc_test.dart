import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Left, Right, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';
import 'package:trading_app/features/trading/domain/usecases/validate_order.dart';
import 'package:trading_app/features/trading/presentation/bloc/order_ticket_bloc.dart';
import 'package:trading_app/features/trading/presentation/ui_models/quantity_input.dart';
import 'package:trading_app/features/trading/presentation/ui_models/ticket_check.dart';

import '../../../../support/mocks.dart';
import '../../../../support/trading_fixtures.dart';

final Quote tcs = quoteAt('TCS', '3150.00');
final Quote itc = quoteAt('ITC', '406.15');

MarketSnapshot snapshot(int revision, List<Quote> quotes) => MarketSnapshot(
      quotes: {for (final quote in quotes) quote.symbol: quote},
      revision: revision,
      ticksReceived: revision,
    );

/// How a ticket for 1 TCS (buy) opens: valued at the price on screen.
OrderTicketState opened() => OrderTicketState(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: const ValidQuantity(1),
      quote: tcs,
      portfolio: Portfolio.initial(),
      check: TicketCheck(orderValue: rs('3150.00')),
    );

void main() {
  setUpAll(() {
    registerFallbackValue(ValidateOrderParam(symbol: 'TCS', side: OrderSide.buy, quantity: 1, price: rs('1.00')));
    registerFallbackValue(const PlaceMarketOrderParam(symbol: 'TCS', side: OrderSide.buy, quantity: 1));
  });

  late MockGetMarketSnapshot getMarketSnapshot;
  late MockWatchQuotes watchQuotes;
  late MockGetPortfolio getPortfolio;
  late MockWatchPortfolio watchPortfolio;
  late MockWatchFeedStatus watchFeedStatus;
  late MockValidateOrder validateOrder;
  late MockPlaceMarketOrder placeMarketOrder;

  setUp(() {
    getMarketSnapshot = MockGetMarketSnapshot();
    watchQuotes = MockWatchQuotes();
    getPortfolio = MockGetPortfolio();
    watchPortfolio = MockWatchPortfolio();
    watchFeedStatus = MockWatchFeedStatus();
    validateOrder = MockValidateOrder();
    placeMarketOrder = MockPlaceMarketOrder();
    when(() => getMarketSnapshot(const NoParams())).thenReturn(Right(snapshot(0, [tcs, itc])));
    when(() => watchQuotes(const NoParams())).thenAnswer((_) => const Stream.empty());
    when(() => getPortfolio(const NoParams())).thenReturn(Right(Portfolio.initial()));
    when(() => watchPortfolio(const NoParams())).thenAnswer((_) => const Stream.empty());
    when(() => watchFeedStatus(const NoParams())).thenAnswer((_) => const Stream.empty());
    when(() => validateOrder(any())).thenReturn(const Right(unit));
  });

  OrderTicketBloc build({String? symbol = 'TCS', OrderSide side = OrderSide.buy}) => OrderTicketBloc(
        param: OrderTicketParam(symbol: symbol, side: side),
        getMarketSnapshot: getMarketSnapshot,
        watchQuotes: watchQuotes,
        getPortfolio: getPortfolio,
        watchPortfolio: watchPortfolio,
        watchFeedStatus: watchFeedStatus,
        validateOrder: validateOrder,
        placeMarketOrder: placeMarketOrder,
      );

  group('opening', () {
    test('a pre-filled ticket shows the price on screen and checks the order', () {
      final bloc = build();

      expect(bloc.state, opened());
      expect(bloc.state.canSubmit, isTrue);
      verify(
        () => validateOrder(ValidateOrderParam(symbol: 'TCS', side: OrderSide.buy, quantity: 1, price: rs('3150.00'))),
      ).called(1);
    });

    test('a blank ticket has nothing to check until a stock is chosen', () {
      final state = build(symbol: null).state;

      expect(state.symbol, isNull);
      expect(state.quote, isNull);
      expect(state.check, TicketCheck.none);
      expect(state.canSubmit, isFalse);
      verifyNever(() => validateOrder(any()));
    });

    test('shows why the order would be rejected', () {
      when(() => validateOrder(any())).thenReturn(const Left(FeedUnavailable()));

      final state = build().state;

      expect(state.check, TicketCheck(orderValue: rs('3150.00'), failure: const FeedUnavailable()));
      expect(state.canSubmit, isFalse);
    });
  });

  group('editing', () {
    blocTest<OrderTicketBloc, OrderTicketState>(
      'values the order as the quantity changes, and explains an invalid one',
      build: build,
      act: (bloc) => bloc
        ..add(const ChangeQuantityEvent('10'))
        ..add(const ChangeQuantityEvent('1.5')),
      expect: () => [
        opened().copyWith(quantity: const ValidQuantity(10), check: TicketCheck(orderValue: rs('31500.00'))),
        opened().copyWith(
          quantity: const InvalidQuantityInput('Quantity must be a whole number of shares'),
          check: TicketCheck.none,
        ),
      ],
    );

    blocTest<OrderTicketBloc, OrderTicketState>(
      'choosing another stock or side checks the order again',
      build: build,
      act: (bloc) => bloc
        ..add(const SelectStockEvent('ITC'))
        ..add(const SelectOrderSideEvent(OrderSide.sell)),
      expect: () => [
        opened().copyWith(symbol: 'ITC', quote: itc, check: TicketCheck(orderValue: rs('406.15'))),
        opened().copyWith(
          symbol: 'ITC',
          side: OrderSide.sell,
          quote: itc,
          check: TicketCheck(orderValue: rs('406.15')),
        ),
      ],
      verify: (_) => verify(
        () => validateOrder(ValidateOrderParam(symbol: 'ITC', side: OrderSide.sell, quantity: 1, price: rs('406.15'))),
      ).called(1),
    );
  });

  group('following', () {
    blocTest<OrderTicketBloc, OrderTicketState>(
      "follows its stock's price and ignores the others",
      setUp: () => when(() => watchQuotes(const NoParams())).thenAnswer(
        (_) => Stream.fromIterable([
          snapshot(1, [tcs, quoteAt('ITC', '410.00')]),
          snapshot(2, [quoteAt('TCS', '3160.00'), itc]),
        ]),
      ),
      build: build,
      act: (bloc) => bloc.add(const WatchOrderTicketEvent()),
      expect: () => [
        opened(), // the catch-up
        opened().copyWith(quote: quoteAt('TCS', '3160.00'), check: TicketCheck(orderValue: rs('3160.00'))),
      ],
    );

    blocTest<OrderTicketBloc, OrderTicketState>(
      'follows the portfolio',
      setUp: () => when(() => watchPortfolio(const NoParams())).thenAnswer((_) => Stream.value(tradedPortfolio)),
      build: build,
      act: (bloc) => bloc.add(const WatchOrderTicketEvent()),
      expect: () => [opened(), opened().copyWith(portfolio: tradedPortfolio)],
    );

    late StreamController<FeedStatus> feedChanges;
    blocTest<OrderTicketBloc, OrderTicketState>(
      'checks the order again when the feed pauses',
      setUp: () {
        feedChanges = StreamController<FeedStatus>();
        when(() => watchFeedStatus(const NoParams())).thenAnswer((_) => feedChanges.stream);
      },
      build: build,
      tearDown: () => feedChanges.close(),
      act: (bloc) async {
        bloc.add(const WatchOrderTicketEvent());
        await Future<void>.delayed(Duration.zero);
        when(() => validateOrder(any())).thenReturn(const Left(FeedUnavailable()));
        feedChanges.add(const FeedStatus(isRunning: false, stockCount: 15));
      },
      expect: () => [
        opened(),
        opened().copyWith(check: TicketCheck(orderValue: rs('3150.00'), failure: const FeedUnavailable())),
      ],
    );
  });

  group('submitting', () {
    blocTest<OrderTicketBloc, OrderTicketState>(
      'places the order and hands over the fill',
      setUp: () => when(() => placeMarketOrder(any())).thenAnswer((_) async => Right(tcsBuy)),
      build: build,
      act: (bloc) => bloc.add(const PlaceMarketOrderEvent()),
      expect: () => [
        opened().copyWith(submission: const SubmissionInProgress()),
        opened().copyWith(submission: SubmissionSucceeded(tcsBuy)),
      ],
      verify: (_) => verify(
        () => placeMarketOrder(const PlaceMarketOrderParam(symbol: 'TCS', side: OrderSide.buy, quantity: 1)),
      ).called(1),
    );

    blocTest<OrderTicketBloc, OrderTicketState>(
      'locks the form once the order is placed',
      setUp: () => when(() => placeMarketOrder(any())).thenAnswer((_) async => Right(tcsBuy)),
      build: build,
      act: (bloc) async {
        bloc.add(const PlaceMarketOrderEvent());
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const ChangeQuantityEvent('5'))
          ..add(const SelectOrderSideEvent(OrderSide.sell))
          ..add(const SelectStockEvent('ITC'))
          ..add(const PlaceMarketOrderEvent());
      },
      expect: () => [
        opened().copyWith(submission: const SubmissionInProgress()),
        opened().copyWith(submission: SubmissionSucceeded(tcsBuy)),
      ],
      verify: (bloc) {
        expect(bloc.state.isBusy, isTrue);
        verify(() => placeMarketOrder(any())).called(1);
      },
    );

    blocTest<OrderTicketBloc, OrderTicketState>(
      'shows why an order was not placed, until the form is edited',
      setUp: () => when(() => placeMarketOrder(any())).thenAnswer((_) async => const Left(OrderNotSaved())),
      build: build,
      act: (bloc) async {
        bloc.add(const PlaceMarketOrderEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ChangeQuantityEvent('2'));
      },
      expect: () => [
        opened().copyWith(submission: const SubmissionInProgress()),
        opened().copyWith(submission: const SubmissionFailed(OrderNotSaved())),
        opened().copyWith(
          quantity: const ValidQuantity(2),
          check: TicketCheck(orderValue: rs('6300.00')),
          submission: const SubmissionIdle(),
        ),
      ],
    );

    blocTest<OrderTicketBloc, OrderTicketState>(
      'reports an unexpected error as a generic failure',
      setUp: () => when(() => placeMarketOrder(any())).thenThrow(StateError('disk on fire')),
      build: build,
      act: (bloc) => bloc.add(const PlaceMarketOrderEvent()),
      expect: () => [
        opened().copyWith(submission: const SubmissionInProgress()),
        opened().copyWith(
          submission: const SubmissionFailed(GenericFailure('Something went wrong. The order was not placed.')),
        ),
      ],
      errors: () => [isA<StateError>()],
    );

    blocTest<OrderTicketBloc, OrderTicketState>(
      'does not send an order that would be rejected',
      setUp: () => when(() => validateOrder(any())).thenReturn(const Left(FeedUnavailable())),
      build: build,
      act: (bloc) => bloc.add(const PlaceMarketOrderEvent()),
      expect: () => const <OrderTicketState>[],
      verify: (_) => verifyNever(() => placeMarketOrder(any())),
    );
  });

  test('params are equal by value', () {
    expect(const OrderTicketParam(symbol: 'TCS'), const OrderTicketParam(symbol: 'TCS'));
    expect(const OrderTicketParam(symbol: 'TCS'), isNot(const OrderTicketParam(symbol: 'TCS', side: OrderSide.sell)));
  });
}
