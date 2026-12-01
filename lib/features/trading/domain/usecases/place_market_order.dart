import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/error/storage_failure.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/core/utils/serial_queue.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/services/portfolio_engine.dart';

/// Places a market order and returns the executed [Order].
///
/// The order fills at the newest traded price at the moment it is processed
/// (`MarketRepository.latestQuote`), not at the possibly frame-old price on
/// screen. Orders are processed strictly one at a time, each against the
/// portfolio the previous one left, and a fill is published only once it has
/// been saved.
///
/// Fails with `UnknownStockFailure`, an [OrderFailure] (feed paused, rule
/// broken, not saved) or a [GenericFailure].
class PlaceMarketOrder implements UseCase<Order, PlaceMarketOrderParam> {
  PlaceMarketOrder({
    required this.portfolioRepository,
    required this.marketRepository,
    required this.idGenerator,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final PortfolioRepository portfolioRepository;
  final MarketRepository marketRepository;
  final IdGenerator idGenerator;
  final DateTime Function() clock;

  /// Registered as a singleton, so every caller shares this queue.
  final SerialQueue _queue = SerialQueue();

  @override
  Future<Either<Failure, Order>> call(PlaceMarketOrderParam params) => _queue.run(
        () => marketRepository.latestQuote(params.symbol).fold<Future<Either<Failure, Order>>>(
              (failure) async => Left(failure),
              (quote) => _fill(params, quote.ltp),
            ),
      );

  Future<Either<Failure, Order>> _fill(PlaceMarketOrderParam params, Money price) async {
    if (!marketRepository.feedStatus.isRunning) {
      return const Left(FeedUnavailable());
    }

    final result = PortfolioEngine.execute(
      portfolioRepository.portfolio,
      orderId: idGenerator.next('ORD'),
      symbol: params.symbol,
      side: params.side,
      quantity: params.quantity,
      price: price,
      at: clock(),
    );
    return result.fold<Future<Either<Failure, Order>>>(
      (rejection) async => Left(rejection),
      (fill) async {
        final saved = await portfolioRepository.save(fill.portfolio);
        return saved.fold<Either<Failure, Order>>(
          (failure) => Left(failure is StorageFailure ? const OrderNotSaved() : _notPlaced),
          (_) => Right(fill.order),
        );
      },
    );
  }

  static const Failure _notPlaced = GenericFailure('Something went wrong. The order was not placed.');
}

class PlaceMarketOrderParam extends Equatable {
  const PlaceMarketOrderParam({required this.symbol, required this.side, required this.quantity});

  final String symbol;
  final OrderSide side;
  final int quantity;

  @override
  List<Object> get props => [symbol, side, quantity];
}
