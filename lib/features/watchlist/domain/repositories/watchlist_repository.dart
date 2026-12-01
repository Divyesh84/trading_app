import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

/// The user's watchlists, kept in memory and saved to the device.
abstract interface class WatchlistRepository {
  /// The current watchlists. Loaded once at start-up; on first launch these
  /// are the starter lists.
  WatchlistCollection get watchlists;

  /// Each new value of [watchlists].
  Stream<WatchlistCollection> watchWatchlists();

  /// Makes [watchlists] current straight away and saves it in the
  /// background: the UI never waits on storage. If a save fails, the next
  /// change saves the full state again.
  void save(WatchlistCollection watchlists);
}
