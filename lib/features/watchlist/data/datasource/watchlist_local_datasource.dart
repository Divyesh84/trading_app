import 'package:trading_app/features/watchlist/data/models/watchlist_model.dart';

/// Reads and writes the saved watchlists on the device.
abstract interface class WatchlistLocalDataSource {
  /// The saved watchlists, or null if there are none (first launch) or the
  /// save is unreadable.
  WatchlistCollectionModel? load();

  /// Throws a `StorageException` if the watchlists couldn't be written.
  Future<void> save(WatchlistCollectionModel watchlists);
}
