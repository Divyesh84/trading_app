import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart' show Either, Left;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/bloc/safe_bloc.dart';
import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/usecases/get_market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/watch_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/watch_quotes.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/get_portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';
import 'package:trading_app/features/trading/domain/usecases/validate_order.dart';
import 'package:trading_app/features/trading/domain/usecases/watch_portfolio.dart';
import 'package:trading_app/features/trading/presentation/ui_models/quantity_input.dart';
import 'package:trading_app/features/trading/presentation/ui_models/ticket_check.dart';

part 'order_ticket_event.dart';
part 'order_ticket_state.dart';

/// The Buy/Sell ticket for one market order.
///
/// Holds the form (stock, side, quantity) and follows the stock's price,
/// the portfolio and the feed, checking the order again whenever any of
/// them changes ([OrderTicketState.check]): the ticket always shows whether
/// the order would be accepted right now, and submit is only enabled when
/// it would. Submitting places the order ([OrderTicketState.submission]);
/// it fills at the price at that moment, which may differ from the one on
/// screen by the time it is processed.
class OrderTicketBloc extends SafeBloc<OrderTicketEvent, OrderTicketState> {
  OrderTicketBloc({
    required OrderTicketParam param,
    required GetMarketSnapshot getMarketSnapshot,
    required WatchQuotes watchQuotes,
    required GetPortfolio getPortfolio,
    required WatchPortfolio watchPortfolio,
    required WatchFeedStatus watchFeedStatus,
    required ValidateOrder validateOrder,
    required PlaceMarketOrder placeMarketOrder,
  })  : _getMarketSnapshot = getMarketSnapshot,
        _watchQuotes = watchQuotes,
        _getPortfolio = getPortfolio,
        _watchPortfolio = watchPortfolio,
        _watchFeedStatus = watchFeedStatus,
        _validateOrder = validateOrder,
        _placeMarketOrder = placeMarketOrder,
        super(
          _checked(
            validateOrder,
            OrderTicketState(
              symbol: param.symbol,
              side: param.side,
              quantity: const ValidQuantity(OrderTicketState.defaultQuantity),
              quote: _quoteOnScreen(getMarketSnapshot, param.symbol),
              portfolio: getPortfolio(const NoParams()).getOrElse(Portfolio.initial),
            ),
          ),
        ) {
    on<WatchOrderTicketEvent>(_onWatchOrderTicket);
    on<SelectStockEvent>(_onSelectStock);
    on<SelectOrderSideEvent>(_onSelectOrderSide);
    on<ChangeQuantityEvent>(_onChangeQuantity);
    on<PlaceMarketOrderEvent>(_onPlaceMarketOrder);
  }

  final GetMarketSnapshot _getMarketSnapshot;
  final WatchQuotes _watchQuotes;
  final GetPortfolio _getPortfolio;
  final WatchPortfolio _watchPortfolio;
  final WatchFeedStatus _watchFeedStatus;
  final ValidateOrder _validateOrder;
  final PlaceMarketOrder _placeMarketOrder;

  Future<void> _onWatchOrderTicket(WatchOrderTicketEvent event, Emitter<OrderTicketState> emit) async {
    // Catch up with anything that changed between construction and now,
    // then follow every change.
    emit(
      _recheck(
        state.copyWith(
          quote: _quoteOnScreen(_getMarketSnapshot, state.symbol),
          portfolio: _getPortfolio(const NoParams()).getOrElse(() => state.portfolio),
        ),
      ),
    );
    await Future.wait([
      emit.forEach(_watchQuotes(const NoParams()), onData: _withQuoteFrom),
      emit.forEach(
        _watchPortfolio(const NoParams()),
        onData: (portfolio) => _recheck(state.copyWith(portfolio: portfolio)),
      ),
      // Pausing the feed blocks the order; resuming unblocks it.
      emit.forEach(_watchFeedStatus(const NoParams()), onData: (_) => _recheck(state)),
    ]);
  }

  void _onSelectStock(SelectStockEvent event, Emitter<OrderTicketState> emit) {
    if (state.isBusy) {
      return;
    }
    emit(
      _recheck(
        state.copyWith(
          symbol: event.symbol,
          quote: _quoteOnScreen(_getMarketSnapshot, event.symbol),
          submission: const SubmissionIdle(),
        ),
      ),
    );
  }

  void _onSelectOrderSide(SelectOrderSideEvent event, Emitter<OrderTicketState> emit) {
    if (state.isBusy) {
      return;
    }
    emit(_recheck(state.copyWith(side: event.side, submission: const SubmissionIdle())));
  }

  void _onChangeQuantity(ChangeQuantityEvent event, Emitter<OrderTicketState> emit) {
    if (state.isBusy) {
      return;
    }
    emit(
      _recheck(
        state.copyWith(quantity: QuantityInput.parse(event.text), submission: const SubmissionIdle()),
      ),
    );
  }

  Future<void> _onPlaceMarketOrder(PlaceMarketOrderEvent event, Emitter<OrderTicketState> emit) async {
    final symbol = state.symbol;
    final quantity = state.quantity;
    // The button is disabled in these cases; this also stops a double tap.
    if (!state.canSubmit || symbol == null || quantity is! ValidQuantity) {
      return;
    }

    emit(state.copyWith(submission: const SubmissionInProgress()));
    Either<Failure, Order> result;
    try {
      result = await _placeMarketOrder(
        PlaceMarketOrderParam(symbol: symbol, side: state.side, quantity: quantity.value),
      );
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      result = const Left(GenericFailure('Something went wrong. The order was not placed.'));
    }
    emit(
      state.copyWith(
        submission: result.fold<OrderSubmission>(SubmissionFailed.new, SubmissionSucceeded.new),
      ),
    );
  }

  /// A new snapshot usually moves other stocks only; then nothing changes.
  OrderTicketState _withQuoteFrom(MarketSnapshot snapshot) {
    final symbol = state.symbol;
    if (symbol == null) {
      return state;
    }
    final quote = snapshot.quotes[symbol];
    return quote == null || quote == state.quote ? state : _recheck(state.copyWith(quote: quote));
  }

  OrderTicketState _recheck(OrderTicketState next) => _checked(_validateOrder, next);

  static OrderTicketState _checked(ValidateOrder validateOrder, OrderTicketState state) {
    final symbol = state.symbol;
    final quote = state.quote;
    final quantity = state.quantity;
    if (symbol == null || quote == null || quantity is! ValidQuantity) {
      return state.copyWith(check: TicketCheck.none);
    }
    final result = validateOrder(
      ValidateOrderParam(symbol: symbol, side: state.side, quantity: quantity.value, price: quote.ltp),
    );
    return state.copyWith(
      check: TicketCheck(
        orderValue: quote.ltp * quantity.value,
        failure: result.fold<Failure?>((failure) => failure, (_) => null),
      ),
    );
  }

  /// The stock's quote as every other screen shows it right now.
  static Quote? _quoteOnScreen(GetMarketSnapshot getMarketSnapshot, String? symbol) => symbol == null
      ? null
      : getMarketSnapshot(const NoParams()).fold<Quote?>((_) => null, (snapshot) => snapshot.quotes[symbol]);
}

/// What a new ticket opens with: a stock (null for a blank ticket, where it
/// is chosen in the form) and a side.
class OrderTicketParam extends Equatable {
  const OrderTicketParam({this.symbol, this.side = OrderSide.buy});

  final String? symbol;
  final OrderSide side;

  @override
  List<Object?> get props => [symbol, side];
}
