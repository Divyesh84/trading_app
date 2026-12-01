import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Opens a watchlist (switches tab).
class SelectWatchlist implements SyncUseCase<Unit, SelectWatchlistParam> {
  const SelectWatchlist({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(SelectWatchlistParam params) {
    final current = watchlistRepository.watchlists;
    if (current.byId(params.watchlistId) == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    if (current.selectedId != params.watchlistId) {
      watchlistRepository.save(current.withSelected(params.watchlistId));
    }
    return const Right(unit);
  }
}

class SelectWatchlistParam extends Equatable {
  const SelectWatchlistParam(this.watchlistId);

  final String watchlistId;

  @override
  List<Object> get props => [watchlistId];
}
