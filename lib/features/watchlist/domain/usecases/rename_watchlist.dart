import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Renames a watchlist, with the same name rules as creating one.
class RenameWatchlist implements SyncUseCase<Unit, RenameWatchlistParam> {
  const RenameWatchlist({required this.watchlistRepository});

  final WatchlistRepository watchlistRepository;

  @override
  Either<Failure, Unit> call(RenameWatchlistParam params) {
    final current = watchlistRepository.watchlists;
    final list = current.byId(params.watchlistId);
    if (list == null) {
      return Left(WatchlistNotFound(params.watchlistId));
    }
    final invalid = current.validateName(params.name, excludingId: list.id);
    if (invalid != null) {
      return Left(invalid);
    }
    watchlistRepository.save(current.withReplaced(list.renamed(params.name.trim())));
    return const Right(unit);
  }
}

class RenameWatchlistParam extends Equatable {
  const RenameWatchlistParam(this.watchlistId, this.name);

  final String watchlistId;
  final String name;

  @override
  List<Object> get props => [watchlistId, name];
}
