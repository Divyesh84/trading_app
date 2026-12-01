import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Creates an empty watchlist and opens it. Fails when the name is invalid
/// or the user already has the maximum number of lists.
class CreateWatchlist implements SyncUseCase<Watchlist, CreateWatchlistParam> {
  const CreateWatchlist({required this.watchlistRepository, required this.idGenerator});

  final WatchlistRepository watchlistRepository;
  final IdGenerator idGenerator;

  @override
  Either<Failure, Watchlist> call(CreateWatchlistParam params) {
    final current = watchlistRepository.watchlists;
    if (!current.canCreate) {
      return const Left(WatchlistLimitReached(WatchlistCollection.maxWatchlists));
    }
    final invalid = current.validateName(params.name);
    if (invalid != null) {
      return Left(invalid);
    }
    final list = Watchlist(id: idGenerator.next('WL'), name: params.name.trim(), symbols: const []);
    watchlistRepository.save(current.withAdded(list));
    return Right(list);
  }
}

class CreateWatchlistParam extends Equatable {
  const CreateWatchlistParam(this.name);

  final String name;

  @override
  List<Object> get props => [name];
}
