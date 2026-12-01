import 'dart:async';

import 'package:trading_app/core/bloc/safe_cubit.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/get_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/set_tick_rate.dart';
import 'package:trading_app/features/market/domain/usecases/start_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/stop_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/watch_feed_status.dart';

/// The feed's on/off state and tick rate: drives the LIVE pill, the debug
/// sheet and the "orders are blocked while paused" check.
///
/// A cubit rather than a bloc because every action is a direct command
/// (start, stop, set rate) with no event flow to model.
class MarketFeedCubit extends SafeCubit<FeedStatus> {
  MarketFeedCubit({
    required GetFeedStatus getFeedStatus,
    required WatchFeedStatus watchFeedStatus,
    required StartMarketFeed startMarketFeed,
    required StopMarketFeed stopMarketFeed,
    required SetTickRate setTickRate,
  })  : _startMarketFeed = startMarketFeed,
        _stopMarketFeed = stopMarketFeed,
        _setTickRate = setTickRate,
        super(getFeedStatus(const NoParams()).getOrElse(() => _unknownStatus)) {
    _statusSubscription = watchFeedStatus(const NoParams()).listen(emit);
  }

  static const FeedStatus _unknownStatus = FeedStatus(isRunning: false, stockCount: 0);

  final StartMarketFeed _startMarketFeed;
  final StopMarketFeed _stopMarketFeed;
  final SetTickRate _setTickRate;
  late final StreamSubscription<FeedStatus> _statusSubscription;

  /// True when *we* paused the feed because the app went to the background,
  /// so we only auto-resume a feed the user didn't pause themselves.
  bool _pausedForBackground = false;

  void start() {
    _pausedForBackground = false;
    _startMarketFeed(const NoParams());
  }

  void stop() {
    _pausedForBackground = false;
    _stopMarketFeed(const NoParams());
  }

  /// The debug sheet only offers rates when [FeedStatus.isRateAdjustable],
  /// so this can't fail from the UI; a fixed-rate feed simply ignores it.
  void setTickRate(double ticksPerSecondPerStock) =>
      _setTickRate(SetTickRateParam(ticksPerSecondPerStock));

  /// Stops a running feed while the app is in the background (no point
  /// simulating prices nobody can see).
  void pauseForBackground() {
    if (!state.isRunning) {
      return;
    }
    _stopMarketFeed(const NoParams());
    _pausedForBackground = true;
  }

  /// Restarts the feed if [pauseForBackground] stopped it.
  void resumeFromBackground() {
    if (!_pausedForBackground) {
      return;
    }
    start();
  }

  @override
  Future<void> close() async {
    await _statusSubscription.cancel();
    return super.close();
  }
}
