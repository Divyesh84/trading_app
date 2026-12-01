import 'package:mocktail/mocktail.dart';

import 'package:trading_app/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app/features/market/domain/usecases/get_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/get_market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/set_tick_rate.dart';
import 'package:trading_app/features/market/domain/usecases/start_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/stop_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/watch_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/watch_quotes.dart';

// Market
class MockMarketRepository extends Mock implements MarketRepository {}

class MockGetMarketSnapshot extends Mock implements GetMarketSnapshot {}

class MockWatchQuotes extends Mock implements WatchQuotes {}

class MockGetFeedStatus extends Mock implements GetFeedStatus {}

class MockWatchFeedStatus extends Mock implements WatchFeedStatus {}

class MockStartMarketFeed extends Mock implements StartMarketFeed {}

class MockStopMarketFeed extends Mock implements StopMarketFeed {}

class MockSetTickRate extends Mock implements SetTickRate {}
