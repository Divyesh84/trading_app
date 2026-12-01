import 'package:dartz/dartz.dart' show Either, Unit;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

/// Live prices and control of the feed that produces them.
abstract interface class MarketRepository {
  /// Every stock's quote as currently shown on screen.
  MarketSnapshot get snapshot;

  /// Each new [snapshot]. However fast the feed ticks, at most one is
  /// published per frame.
  Stream<MarketSnapshot> watchQuotes();

  /// The newest quote for [symbol], including ticks not yet on screen.
  /// Market orders fill at this price.
  Either<Failure, Quote> latestQuote(String symbol);

  FeedStatus get feedStatus;

  /// Each change of [feedStatus] (started, stopped, new tick rate).
  Stream<FeedStatus> watchFeedStatus();

  void startFeed();

  void stopFeed();

  /// Fails with `FixedTickRateFailure` when the feed's rate can't change.
  Either<Failure, Unit> setTickRate(double ticksPerSecondPerStock);
}
