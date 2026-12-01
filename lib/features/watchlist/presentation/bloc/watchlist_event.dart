part of 'watchlist_bloc.dart';

sealed class WatchlistEvent {
  const WatchlistEvent();
}

/// Starts following the saved watchlists. Added once, when the bloc is
/// created.
final class WatchWatchlistsEvent extends WatchlistEvent {
  const WatchWatchlistsEvent();
}

final class CreateWatchlistEvent extends WatchlistEvent {
  const CreateWatchlistEvent(this.name);

  final String name;
}

final class RenameWatchlistEvent extends WatchlistEvent {
  const RenameWatchlistEvent(this.watchlistId, this.name);

  final String watchlistId;
  final String name;
}

final class DeleteWatchlistEvent extends WatchlistEvent {
  const DeleteWatchlistEvent(this.watchlistId);

  final String watchlistId;
}

final class SelectWatchlistEvent extends WatchlistEvent {
  const SelectWatchlistEvent(this.watchlistId);

  final String watchlistId;
}

final class ReorderWatchlistsEvent extends WatchlistEvent {
  const ReorderWatchlistsEvent(this.oldIndex, this.newIndex);

  final int oldIndex;
  final int newIndex;
}

final class UpdateWatchlistStocksEvent extends WatchlistEvent {
  const UpdateWatchlistStocksEvent(this.watchlistId, this.symbols);

  final String watchlistId;
  final Set<String> symbols;
}

/// Puts a removed stock back (the "Undo" on the removal snackbar).
final class AddStockToWatchlistEvent extends WatchlistEvent {
  const AddStockToWatchlistEvent(this.watchlistId, this.symbol, {this.index});

  final String watchlistId;
  final String symbol;
  final int? index;
}

final class RemoveStockFromWatchlistEvent extends WatchlistEvent {
  const RemoveStockFromWatchlistEvent(this.watchlistId, this.symbol);

  final String watchlistId;
  final String symbol;
}

final class ReorderWatchlistStocksEvent extends WatchlistEvent {
  const ReorderWatchlistStocksEvent(this.watchlistId, this.oldIndex, this.newIndex);

  final String watchlistId;
  final int oldIndex;
  final int newIndex;
}
