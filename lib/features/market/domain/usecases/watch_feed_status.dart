import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Each change of the feed's status: started, stopped or a new tick rate.
class WatchFeedStatus implements StreamUseCase<FeedStatus, NoParams> {
  const WatchFeedStatus({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Stream<FeedStatus> call(NoParams params) => marketRepository.watchFeedStatus();
}
