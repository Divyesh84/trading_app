import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/services/order_validator.dart';

/// Checks an order against the current wallet, holdings and feed without
/// placing it. The order ticket runs this as the user types and as prices
/// tick, at the price on screen, so submit is only enabled for an order
/// that would be accepted; `PlaceMarketOrder` applies the same rules at the
/// execution price.
///
/// Fails with the [OrderFailure] that would reject the order.
class ValidateOrder implements SyncUseCase<Unit, ValidateOrderParam> {
  const ValidateOrder({required this.portfolioRepository, required this.marketRepository});

  final PortfolioRepository portfolioRepository;
  final MarketRepository marketRepository;

  @override
  Either<Failure, Unit> call(ValidateOrderParam params) {
    if (!marketRepository.feedStatus.isRunning) {
      return const Left(FeedUnavailable());
    }
    final rejection = OrderValidator.validate(
      portfolio: portfolioRepository.portfolio,
      symbol: params.symbol,
      side: params.side,
      quantity: params.quantity,
      price: params.price,
    );
    return rejection == null ? const Right(unit) : Left(rejection);
  }
}

class ValidateOrderParam extends Equatable {
  const ValidateOrderParam({
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
  });

  final String symbol;
  final OrderSide side;
  final int quantity;

  /// The price the order is checked at: the LTP on screen.
  final Money price;

  @override
  List<Object> get props => [symbol, side, quantity, price];
}
