import 'package:dartz/dartz.dart' show Either, Right, Unit, unit;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Pauses live prices. Market orders are refused until the feed restarts.
class StopMarketFeed implements SyncUseCase<Unit, NoParams> {
  const StopMarketFeed({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Either<Failure, Unit> call(NoParams params) {
    marketRepository.stopFeed();
    return const Right(unit);
  }
}
