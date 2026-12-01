import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Adds a stock to a watchlist, at [AddStockToWatchlistParam.index] or at
/// the end. Used to undo a removal. Unknown or already-listed stocks are
/// ignored.
class AddStockToWatchlist implements SyncUseCase<Unit, AddStockToWatchlistParam> {
  const AddStockToWatchlist({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(AddStockToWatchlistParam params) {
    final current = watchlistRepository.watchlists;
    final list = current.byId(params.watchlistId);
    if (list == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    watchlistRepository.save(current.withReplaced(list.withStock(params.symbol, index: params.index)));
    return const Right(unit);
  }
}

class AddStockToWatchlistParam extends Equatable {
  const AddStockToWatchlistParam(this.watchlistId, this.symbol, {this.index});

  final String watchlistId;
  final String symbol;
  final int? index;

  @override
  List<Object?> get props => [watchlistId, symbol, index];
}
