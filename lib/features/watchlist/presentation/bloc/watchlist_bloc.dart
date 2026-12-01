import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/bloc/safe_bloc.dart';
import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/usecases/add_stock_to_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/create_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/delete_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/get_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/remove_stock_from_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/rename_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/select_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/update_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watch_watchlists.dart';

part 'watchlist_event.dart';
part 'watchlist_state.dart';

/// The user's watchlists for the Watchlist tab and its sheets and dialogs.
///
/// Data flows one way: an event runs its use case, the use case saves
/// through the repository, and the repository's stream brings the new lists
/// back here ([WatchWatchlistsEvent]). So the state can never drift from
/// what is stored, and a change made anywhere else shows up too. A use case
/// that fails is reported through [WatchlistState.failure].
class WatchlistBloc extends SafeBloc<WatchlistEvent, WatchlistState> {
  WatchlistBloc({
    required GetWatchlists getWatchlists,
    required WatchWatchlists watchWatchlists,
    required CreateWatchlist createWatchlist,
    required RenameWatchlist renameWatchlist,
    required DeleteWatchlist deleteWatchlist,
    required SelectWatchlist selectWatchlist,
    required ReorderWatchlists reorderWatchlists,
    required UpdateWatchlistStocks updateWatchlistStocks,
    required AddStockToWatchlist addStockToWatchlist,
    required RemoveStockFromWatchlist removeStockFromWatchlist,
    required ReorderWatchlistStocks reorderWatchlistStocks,
  })  : _getWatchlists = getWatchlists,
        _watchWatchlists = watchWatchlists,
        super(WatchlistState(watchlists: getWatchlists(const NoParams()).getOrElse(() => WatchlistCollection.empty))) {
    on<WatchWatchlistsEvent>(_onWatchWatchlists);
    on<CreateWatchlistEvent>((event, emit) => _report(emit, createWatchlist(CreateWatchlistParam(event.name))));
    on<RenameWatchlistEvent>(
      (event, emit) => _report(emit, renameWatchlist(RenameWatchlistParam(event.watchlistId, event.name))),
    );
    on<DeleteWatchlistEvent>(
      (event, emit) => _report(emit, deleteWatchlist(DeleteWatchlistParam(event.watchlistId))),
    );
    on<SelectWatchlistEvent>(
      (event, emit) => _report(emit, selectWatchlist(SelectWatchlistParam(event.watchlistId))),
    );
    on<ReorderWatchlistsEvent>(
      (event, emit) => _report(emit, reorderWatchlists(ReorderWatchlistsParam(event.oldIndex, event.newIndex))),
    );
    on<UpdateWatchlistStocksEvent>(
      (event, emit) => _report(emit, updateWatchlistStocks(UpdateWatchlistStocksParam(event.watchlistId, event.symbols))),
    );
    on<AddStockToWatchlistEvent>(
      (event, emit) => _report(
        emit,
        addStockToWatchlist(AddStockToWatchlistParam(event.watchlistId, event.symbol, index: event.index)),
      ),
    );
    on<RemoveStockFromWatchlistEvent>(
      (event, emit) => _report(emit, removeStockFromWatchlist(RemoveStockFromWatchlistParam(event.watchlistId, event.symbol))),
    );
    on<ReorderWatchlistStocksEvent>(
      (event, emit) => _report(
        emit,
        reorderWatchlistStocks(ReorderWatchlistStocksParam(event.watchlistId, event.oldIndex, event.newIndex)),
      ),
    );
  }

  final GetWatchlists _getWatchlists;
  final WatchWatchlists _watchWatchlists;

  Future<void> _onWatchWatchlists(WatchWatchlistsEvent event, Emitter<WatchlistState> emit) {
    // Catch up with any change made between construction and now, then
    // follow every new value.
    emit(WatchlistState(watchlists: _getWatchlists(const NoParams()).getOrElse(() => state.watchlists)));
    return emit.forEach(
      _watchWatchlists(const NoParams()),
      onData: (watchlists) => WatchlistState(watchlists: watchlists),
    );
  }

  /// Successful changes arrive through the repository stream, so only a
  /// failure needs emitting here.
  void _report(Emitter<WatchlistState> emit, Either<Failure, Object?> result) => result.fold(
        (failure) => emit(WatchlistState(watchlists: state.watchlists, failure: failure)),
        (_) {},
      );
}
