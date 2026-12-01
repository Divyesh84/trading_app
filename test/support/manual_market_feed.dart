import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/data/market_data_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';

/// A feed the test drives by hand. Opens every stock at its previous close
/// so expected values are easy to read, and delivers ticks synchronously.
class ManualMarketFeed implements MarketDataFeed {
  ManualMarketFeed({Map<String, Money>? openingPrices})
      : _openingPrices = openingPrices ??
            {for (final stock in StockUniverse.all) stock.symbol: stock.previousClose};

  final Map<String, Money> _openingPrices;
  final StreamController<PriceTick> _ticks = StreamController<PriceTick>.broadcast(sync: true);
  final ValueNotifier<bool> _running = ValueNotifier<bool>(true);

  @override
  Map<String, Money> get openingPrices => _openingPrices;

  @override
  Stream<PriceTick> get ticks => _ticks.stream;

  @override
  ValueListenable<bool> get isRunning => _running;

  @override
  void start() => _running.value = true;

  @override
  void stop() => _running.value = false;

  @override
  Future<void> dispose() async {
    _running.dispose();
    await _ticks.close();
  }

  void push(String symbol, Money price) {
    _ticks.add(PriceTick(symbol: symbol, price: price, timestamp: DateTime(2026, 11, 30, 10)));
  }

  void pushPrice(String symbol, String rupees) => push(symbol, Money.parse(rupees));

  /// Simulates a broken connection: the stream delivers an error event.
  void pushError(Object error) => _ticks.addError(error);
}
