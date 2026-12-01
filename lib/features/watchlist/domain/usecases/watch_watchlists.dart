import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Every change to the user's watchlists.
class WatchWatchlists implements StreamUseCase<WatchlistCollection, NoParams> {
  const WatchWatchlists({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Stream<WatchlistCollection> call(NoParams params) => watchlistRepository.watchWatchlists();
}
