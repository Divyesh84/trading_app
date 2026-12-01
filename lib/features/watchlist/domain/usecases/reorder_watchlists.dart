import 'package:dartz/dartz.dart' show Either, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Moves a watchlist (its tab) with `onReorderItem` index semantics. The
/// open list stays open; an out-of-range move is ignored.
class ReorderWatchlists implements SyncUseCase<Unit, ReorderWatchlistsParam> {
  const ReorderWatchlists({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(ReorderWatchlistsParam params) {
    final current = watchlistRepository.watchlists;
    final moved = current.withListMoved(params.oldIndex, params.newIndex);
    if (!identical(moved, current)) {
      watchlistRepository.save(moved);
    }
    return const Right(unit);
  }
}

class ReorderWatchlistsParam extends Equatable {
  const ReorderWatchlistsParam(this.oldIndex, this.newIndex);

  final int oldIndex;
  final int newIndex;

  @override
  List<Object> get props => [oldIndex, newIndex];
}
