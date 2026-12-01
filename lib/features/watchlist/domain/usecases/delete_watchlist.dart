import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Deletes a watchlist. If it was open, its neighbour opens.
class DeleteWatchlist implements SyncUseCase<Unit, DeleteWatchlistParam> {
  const DeleteWatchlist({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(DeleteWatchlistParam params) {
    final current = watchlistRepository.watchlists;
    if (current.byId(params.watchlistId) == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    watchlistRepository.save(current.without(params.watchlistId));
    return const Right(unit);
  }
}

class DeleteWatchlistParam extends Equatable {
  const DeleteWatchlistParam(this.watchlistId);

  final String watchlistId;

  @override
  List<Object> get props => [watchlistId];
}
