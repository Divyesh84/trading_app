import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

/// The starter lists with fixed ids, for tests that need predictable data.
final Watchlist mine = Watchlist(
  id: 'WL-1',
  name: 'My Watchlist',
  symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'],
);

final Watchlist banks = Watchlist(
  id: 'WL-2',
  name: 'Banks',
  symbols: const ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
);

/// [mine] and [banks], with [mine] open.
final WatchlistCollection starter = WatchlistCollection(watchlists: [mine, banks], selectedId: mine.id);
