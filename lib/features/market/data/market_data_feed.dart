import 'package:flutter/foundation.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// A source of live prices.
///
/// The app creates exactly one feed and hands it to the `QuoteStore`, which
/// is the only thing that listens to it. Every screen reads prices from the
/// store, so the feed is the single source of price data for the whole app.
/// A real implementation (WebSocket, etc.) would implement this interface.
abstract interface class MarketDataFeed {
  /// The opening price of every instrument this feed publishes.
  Map<String, Money> get openingPrices;

  /// Every trade print, in order. A broadcast stream.
  Stream<PriceTick> get ticks;

  /// Whether ticks are currently flowing.
  ValueListenable<bool> get isRunning;

  void start();

  void stop();

  Future<void> dispose();
}
