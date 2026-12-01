import 'dart:async';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/data/datasource/market_feed_datasource.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// A feed the test drives by hand. Opens every stock at its previous close
/// so expected values are easy to read, and delivers ticks synchronously.
/// Its tick rate is fixed (there is no timer).
class ManualMarketFeed implements MarketFeedDataSource {
  ManualMarketFeed({Map<String, Money>? openingPrices})
      : _openingPrices = openingPrices ??
            {for (final stock in StockUniverse.all) stock.symbol: stock.previousClose};

  final Map<String, Money> _openingPrices;
  final StreamController<PriceTick> _ticks = StreamController<PriceTick>.broadcast(sync: true);
  final StreamController<bool> _runningChanges = StreamController<bool>.broadcast(sync: true);
  bool _running = true;

  @override
  Map<String, Money> get openingPrices => _openingPrices;

  @override
  Stream<PriceTick> get ticks => _ticks.stream;

  @override
  bool get isRunning => _running;

  @override
  Stream<bool> watchRunning() => _runningChanges.stream;

  @override
  void start() => _setRunning(true);

  @override
  void stop() => _setRunning(false);

  @override
  double? get ticksPerSecondPerStock => null;

  @override
  void changeTickRate(double ticksPerSecondPerStock) =>
      throw UnsupportedError('The manual test feed has no tick rate');

  @override
  Future<void> dispose() async {
    await _runningChanges.close();
    await _ticks.close();
  }

  void push(String symbol, Money price) {
    _ticks.add(PriceTick(symbol: symbol, price: price, timestamp: DateTime(2026, 11, 30, 10)));
  }

  void pushPrice(String symbol, String rupees) => push(symbol, Money.parse(rupees));

  /// Simulates a broken connection: the stream delivers an error event.
  void pushError(Object error) => _ticks.addError(error);

  void _setRunning(bool running) {
    if (_running == running) {
      return;
    }
    _running = running;
    _runningChanges.add(running);
  }
}
