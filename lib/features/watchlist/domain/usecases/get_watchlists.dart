import 'package:dartz/dartz.dart' show Either, Right;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// The user's watchlists as they are now.
class GetWatchlists implements SyncUseCase<WatchlistCollection, NoParams> {
  const GetWatchlists({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, WatchlistCollection> call(NoParams params) => Right(watchlistRepository.watchlists);
}
