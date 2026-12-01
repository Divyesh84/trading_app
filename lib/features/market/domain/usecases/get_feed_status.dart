import 'package:dartz/dartz.dart' show Either, Right;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Whether prices are flowing, and the feed's tick rate.
class GetFeedStatus implements SyncUseCase<FeedStatus, NoParams> {
  const GetFeedStatus({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Either<Failure, FeedStatus> call(NoParams params) => Right(marketRepository.feedStatus);
}
