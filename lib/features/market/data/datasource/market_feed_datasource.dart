import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';

/// A source of live trade prints. The app ships with a simulator
/// (`MockMarketFeedDataSource`); a WebSocket connection to an exchange
/// would implement the same interface without touching any other layer.
abstract interface class MarketFeedDataSource {
  /// The day's opening price for every instrument the feed covers.
  Map<String, Money> get openingPrices;

  /// Trade prints, in the order they happen.
  Stream<PriceTick> get ticks;

  bool get isRunning;

  /// Each change of [isRunning].
  Stream<bool> watchRunning();

  void start();

  void stop();

  /// The simulated tick rate, or null when this feed's rate is fixed.
  double? get ticksPerSecondPerStock;

  /// Changes the simulated tick rate. Only valid when
  /// [ticksPerSecondPerStock] is not null.
  void changeTickRate(double ticksPerSecondPerStock);

  Future<void> dispose();
}
