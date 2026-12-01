import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app/features/market/domain/usecases/get_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/get_market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/set_tick_rate.dart';
import 'package:trading_app/features/market/domain/usecases/start_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/stop_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/watch_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/watch_quotes.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/usecases/get_portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';
import 'package:trading_app/features/trading/domain/usecases/reset_portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/validate_order.dart';
import 'package:trading_app/features/trading/domain/usecases/watch_portfolio.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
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

// Core
class MockIdGenerator extends Mock implements IdGenerator {}

// Market
class MockMarketRepository extends Mock implements MarketRepository {}

class MockGetMarketSnapshot extends Mock implements GetMarketSnapshot {}

class MockWatchQuotes extends Mock implements WatchQuotes {}

class MockGetFeedStatus extends Mock implements GetFeedStatus {}

class MockWatchFeedStatus extends Mock implements WatchFeedStatus {}

class MockStartMarketFeed extends Mock implements StartMarketFeed {}

class MockStopMarketFeed extends Mock implements StopMarketFeed {}

class MockSetTickRate extends Mock implements SetTickRate {}

// Watchlist
class MockWatchlistRepository extends Mock implements WatchlistRepository {}

class MockGetWatchlists extends Mock implements GetWatchlists {}

class MockWatchWatchlists extends Mock implements WatchWatchlists {}

class MockCreateWatchlist extends Mock implements CreateWatchlist {}

class MockRenameWatchlist extends Mock implements RenameWatchlist {}

class MockDeleteWatchlist extends Mock implements DeleteWatchlist {}

class MockSelectWatchlist extends Mock implements SelectWatchlist {}

class MockReorderWatchlists extends Mock implements ReorderWatchlists {}

class MockUpdateWatchlistStocks extends Mock implements UpdateWatchlistStocks {}

class MockAddStockToWatchlist extends Mock implements AddStockToWatchlist {}

class MockRemoveStockFromWatchlist extends Mock implements RemoveStockFromWatchlist {}

class MockReorderWatchlistStocks extends Mock implements ReorderWatchlistStocks {}

// Trading
class MockPortfolioLocalDataSource extends Mock implements PortfolioLocalDataSource {}

class MockPortfolioRepository extends Mock implements PortfolioRepository {}

class MockGetPortfolio extends Mock implements GetPortfolio {}

class MockWatchPortfolio extends Mock implements WatchPortfolio {}

class MockValidateOrder extends Mock implements ValidateOrder {}

class MockPlaceMarketOrder extends Mock implements PlaceMarketOrder {}

class MockResetPortfolio extends Mock implements ResetPortfolio {}
