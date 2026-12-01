import 'package:dartz/dartz.dart' show Either, Right, Unit, unit;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Starts (or resumes) live prices.
class StartMarketFeed implements SyncUseCase<Unit, NoParams> {
  const StartMarketFeed({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Either<Failure, Unit> call(NoParams params) {
    marketRepository.startFeed();
    return const Right(unit);
  }
}
