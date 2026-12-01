import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Removes a stock from a watchlist.
class RemoveStockFromWatchlist implements SyncUseCase<Unit, RemoveStockFromWatchlistParam> {
  const RemoveStockFromWatchlist({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(RemoveStockFromWatchlistParam params) {
    final current = watchlistRepository.watchlists;
    final list = current.byId(params.watchlistId);
    if (list == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    watchlistRepository.save(current.withReplaced(list.withoutStock(params.symbol)));
    return const Right(unit);
  }
}

class RemoveStockFromWatchlistParam extends Equatable {
  const RemoveStockFromWatchlistParam(this.watchlistId, this.symbol);

  final String watchlistId;
  final String symbol;

  @override
  List<Object?> get props => [watchlistId, symbol];
}
