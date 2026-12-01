import 'package:dartz/dartz.dart' show Either, Right;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Every stock's quote as currently shown on screen.
class GetMarketSnapshot implements SyncUseCase<MarketSnapshot, NoParams> {
  const GetMarketSnapshot({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Either<Failure, MarketSnapshot> call(NoParams params) => Right(marketRepository.snapshot);
}
