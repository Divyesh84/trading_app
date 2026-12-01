import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/data/datasource/market_feed_datasource.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// Default tick rate, overridable at build time:
/// `flutter run --dart-define=TICKS_PER_SECOND=5`.
abstract final class FeedDefaults {
  // The documented `--dart-define` hook for running at a different rate.
  // ignore: do_not_use_environment
  static const String _fromEnvironment = String.fromEnvironment('TICKS_PER_SECOND');

  static double get ticksPerSecondPerStock {
    final parsed = double.tryParse(_fromEnvironment) ?? 2;
    return math.max(
      MockMarketFeedDataSource.minTicksPerSecondPerStock,
      math.min(MockMarketFeedDataSource.maxTicksPerSecondPerStock, parsed),
    );
  }
}

/// Parameters of the simulated price process.
@immutable
class MockFeedConfig {
  const MockFeedConfig({
    this.volatilityPerSqrtSecond = 0.0004,
    this.meanReversionPerSecond = 0.002,
    this.maxOpeningGap = 0.012,
    this.priceBand = 0.10,
  });

  /// Standard deviation of log-returns over one second (0.04%).
  final double volatilityPerSqrtSecond;

  /// Pull back towards the day's open, per second. Keeps prices realistic
  /// over a long session instead of drifting without bound.
  final double meanReversionPerSecond;

  /// Max gap between previous close and today's open (±1.2%).
  final double maxOpeningGap;

  /// Circuit band around previous close (±10%) that prices never leave.
  final double priceBand;
}

/// A simulated exchange feed.
///
/// * Prices follow a mean-reverting random walk (Ornstein–Uhlenbeck on
///   log-price) around the day's open, and always land on the ₹0.05 tick
///   grid. The model runs in `double`, but every published price is an
///   exact integer number of paise; no floating-point value ever leaves
///   this class.
/// * Ticks arrive at [ticksPerSecondPerStock] on average per instrument,
///   with the instrument for each tick chosen at random, so arrivals look
///   like a real feed rather than a metronome.
/// * The rate can be changed while running (debug settings), from 0.2/s up
///   to 50/s per stock (500 ticks/s overall).
class MockMarketFeedDataSource implements MarketFeedDataSource {
  MockMarketFeedDataSource({
    required List<Stock> stocks,
    double ticksPerSecondPerStock = 2,
    MockFeedConfig config = const MockFeedConfig(),
    math.Random? random,
    DateTime Function()? clock,
  })  : assert(stocks.isNotEmpty, 'A feed needs at least one instrument'),
        _stocks = List.unmodifiable(stocks),
        _config = config,
        _random = random ?? math.Random(),
        _clock = clock ?? DateTime.now,
        _ticksPerSecondPerStock = _clampRate(ticksPerSecondPerStock) {
    for (final stock in _stocks) {
      final open = _openingPrice(stock);
      _openingPrices[stock.symbol] = open;
      _prices[stock.symbol] = open;
    }
  }

  static const double minTicksPerSecondPerStock = 0.2;
  static const double maxTicksPerSecondPerStock = 50;

  // The driver timer never fires faster than every 4 ms or slower than
  // every 250 ms; when more than one tick is due per firing, a batch is
  // emitted.
  static const int _minPeriodMicros = 4000;
  static const int _maxPeriodMicros = 250000;

  // After a stall (debugger pause, very slow frame) emit at most this many
  // periods' worth of ticks instead of a huge burst.
  static const int _maxCatchUpPeriods = 10;

  final List<Stock> _stocks;
  final MockFeedConfig _config;
  final math.Random _random;
  final DateTime Function() _clock;
  final Map<String, Money> _openingPrices = {};
  final Map<String, Money> _prices = {};
  final StreamController<PriceTick> _ticks = StreamController<PriceTick>.broadcast();
  final StreamController<bool> _runningChanges = StreamController<bool>.broadcast(sync: true);
  bool _running = false;

  double _ticksPerSecondPerStock;
  Timer? _timer;
  double _ticksPerPeriod = 0;
  double _owedTicks = 0;
  int _lastTimerTick = 0;
  bool _disposed = false;

  @override
  Map<String, Money> get openingPrices => Map.unmodifiable(_openingPrices);

  @override
  Stream<PriceTick> get ticks => _ticks.stream;

  @override
  bool get isRunning => _running;

  @override
  Stream<bool> watchRunning() => _runningChanges.stream;

  @override
  double get ticksPerSecondPerStock => _ticksPerSecondPerStock;

  double get ticksPerSecond => _ticksPerSecondPerStock * _stocks.length;

  /// Changes the tick rate; takes effect immediately if running.
  @override
  void changeTickRate(double ticksPerSecondPerStock) {
    _ticksPerSecondPerStock = _clampRate(ticksPerSecondPerStock);
    if (_running) {
      _restartTimer();
    }
  }

  @override
  void start() {
    if (_disposed || _running) {
      return;
    }
    _setRunning(true);
    _restartTimer();
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    if (!_disposed) {
      _setRunning(false);
    }
  }

  @override
  Future<void> dispose() async {
    stop();
    _disposed = true;
    await _runningChanges.close();
    await _ticks.close();
  }

  void _setRunning(bool running) {
    if (_running == running) {
      return;
    }
    _running = running;
    _runningChanges.add(running);
  }

  /// Publishes [count] ticks right now. The timer calls this; tests call it
  /// directly to drive the feed deterministically.
  @visibleForTesting
  void emitTicks(int count) {
    if (_disposed) {
      return;
    }
    final now = _clock();
    for (var i = 0; i < count; i++) {
      final stock = _stocks[_random.nextInt(_stocks.length)];
      final price = _nextPrice(stock);
      _prices[stock.symbol] = price;
      _ticks.add(PriceTick(symbol: stock.symbol, price: price, timestamp: now));
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    final total = ticksPerSecond;
    final periodMicros = math.max(
      _minPeriodMicros,
      math.min(_maxPeriodMicros, (Duration.microsecondsPerSecond / total).round()),
    );
    _ticksPerPeriod = total * periodMicros / Duration.microsecondsPerSecond;
    _owedTicks = 0;
    _lastTimerTick = 0;
    _timer = Timer.periodic(Duration(microseconds: periodMicros), _onTimer);
  }

  void _onTimer(Timer timer) {
    // `timer.tick` counts elapsed periods, including any the event loop was
    // too busy to deliver, so the long-run rate stays accurate under load.
    final elapsedPeriods = math.min(timer.tick - _lastTimerTick, _maxCatchUpPeriods);
    _lastTimerTick = timer.tick;
    _owedTicks += _ticksPerPeriod * elapsedPeriods;
    final due = _owedTicks.floor();
    _owedTicks -= due;
    if (due > 0) {
      emitTicks(due);
    }
  }

  Money _nextPrice(Stock stock) {
    final current = _prices[stock.symbol]!.paise.toDouble();
    final anchor = _openingPrices[stock.symbol]!.paise.toDouble();
    final reference = stock.previousClose.paise.toDouble();

    // Average time between two ticks of the same instrument.
    final dt = 1 / _ticksPerSecondPerStock;
    final drift = -_config.meanReversionPerSecond * math.log(current / anchor) * dt;
    final shock = _config.volatilityPerSqrtSecond * math.sqrt(dt) * _gaussian();
    var next = current * math.exp(drift + shock);

    final lower = reference * (1 - _config.priceBand);
    final upper = reference * (1 + _config.priceBand);
    next = math.min(upper, math.max(lower, next));
    return _toTickGrid(next);
  }

  Money _openingPrice(Stock stock) {
    final gap = (_random.nextDouble() * 2 - 1) * _config.maxOpeningGap;
    return _toTickGrid(stock.previousClose.paise * (1 + gap));
  }

  static Money _toTickGrid(double paise) {
    final ticks = (paise / kTickSizePaise).round();
    return Money.paise(math.max(1, ticks) * kTickSizePaise);
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1], so log(u1) is finite
    final u2 = _random.nextDouble();
    return math.sqrt(-2.0 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  static double _clampRate(double value) {
    if (value.isNaN) {
      return minTicksPerSecondPerStock;
    }
    return math.max(
      minTicksPerSecondPerStock,
      math.min(maxTicksPerSecondPerStock, value),
    );
  }
}
