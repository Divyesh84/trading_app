import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Moves a stock within a watchlist (`onReorderItem` index semantics).
class ReorderWatchlistStocks implements SyncUseCase<Unit, ReorderWatchlistStocksParam> {
  const ReorderWatchlistStocks({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(ReorderWatchlistStocksParam params) {
    final current = watchlistRepository.watchlists;
    final list = current.byId(params.watchlistId);
    if (list == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    watchlistRepository.save(current.withReplaced(list.withStockMoved(params.oldIndex, params.newIndex)));
    return const Right(unit);
  }
}

class ReorderWatchlistStocksParam extends Equatable {
  const ReorderWatchlistStocksParam(this.watchlistId, this.oldIndex, this.newIndex);

  final String watchlistId;
  final int oldIndex;
  final int newIndex;

  @override
  List<Object?> get props => [watchlistId, oldIndex, newIndex];
}
