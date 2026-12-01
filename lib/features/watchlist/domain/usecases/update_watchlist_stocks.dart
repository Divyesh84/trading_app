import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Makes a set of stocks a watchlist's contents (the "search & add" picker):
/// listed stocks keep their place, new ones are appended, unticked ones go.
class UpdateWatchlistStocks implements SyncUseCase<Unit, UpdateWatchlistStocksParam> {
  const UpdateWatchlistStocks({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(UpdateWatchlistStocksParam params) {
    final current = watchlistRepository.watchlists;
    final list = current.byId(params.watchlistId);
    if (list == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    watchlistRepository.save(current.withReplaced(list.withStocks(params.symbols)));
    return const Right(unit);
  }
}

class UpdateWatchlistStocksParam extends Equatable {
  const UpdateWatchlistStocksParam(this.watchlistId, this.symbols);

  final String watchlistId;
  final Set<String> symbols;

  @override
  List<Object?> get props => [watchlistId, symbols];
}
