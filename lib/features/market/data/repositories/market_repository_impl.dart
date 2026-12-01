import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/market/data/datasource/market_feed_datasource.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/failures/market_failure.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Schedules [flush] to run soon. In the app this is "at the start of the
/// next frame"; tests can run it synchronously or capture it.
typedef FlushScheduler = void Function(VoidCallback flush);

void _flushOnNextFrame(VoidCallback flush) {
  SchedulerBinding.instance.scheduleFrameCallback((_) => flush());
}

/// The single source of truth for prices, and the only subscriber to the
/// [MarketFeedDataSource].
///
/// It keeps two views of every instrument:
///
/// * [latestQuote]: updated synchronously on every tick. Orders execute
///   against this, so a market order always fills at the true last price.
/// * [snapshot] / [watchQuotes]: what the screens show. Ticks are batched
///   ("conflated") and published at most once per frame. However fast the
///   feed runs (the stress setting is 500 ticks/s), the UI gets at most one
///   update per frame, and quotes of stocks that didn't tick keep the same
///   object, so only widgets bound to a stock that moved rebuild.
class MarketRepositoryImpl implements MarketRepository {
  MarketRepositoryImpl({
    required MarketFeedDataSource dataSource,
    List<Stock> stocks = StockUniverse.all,
    FlushScheduler? scheduler,
    DateTime Function()? clock,
  })  : _dataSource = dataSource,
        _stockCount = stocks.length,
        _scheduler = scheduler ?? _flushOnNextFrame {
    final now = (clock ?? DateTime.now)();
    final opening = dataSource.openingPrices;
    for (final stock in stocks) {
      _latest[stock.symbol] = Quote.opening(
        stock,
        open: opening[stock.symbol] ?? stock.previousClose,
        at: now,
      );
    }
    _snapshot = MarketSnapshot(quotes: Map.unmodifiable(_latest), revision: 0, ticksReceived: 0);
    _tickSubscription = dataSource.ticks.listen(_onTick, onError: _onFeedError);
    _runningSubscription = dataSource.watchRunning().listen((_) => _publishStatus());
  }

  final MarketFeedDataSource _dataSource;
  final int _stockCount;
  final FlushScheduler _scheduler;
  final Map<String, Quote> _latest = {};
  final Set<String> _dirty = <String>{};
  final StreamController<MarketSnapshot> _snapshots = StreamController<MarketSnapshot>.broadcast(sync: true);
  final StreamController<FeedStatus> _statuses = StreamController<FeedStatus>.broadcast(sync: true);
  late MarketSnapshot _snapshot;
  late final StreamSubscription<PriceTick> _tickSubscription;
  late final StreamSubscription<bool> _runningSubscription;
  bool _flushScheduled = false;
  bool _disposed = false;
  int _ticksReceived = 0;

  @override
  MarketSnapshot get snapshot => _snapshot;

  @override
  Stream<MarketSnapshot> watchQuotes() => _snapshots.stream;

  @override
  Either<Failure, Quote> latestQuote(String symbol) {
    final quote = _latest[symbol];
    return quote == null ? Left(UnknownStockFailure(symbol)) : Right(quote);
  }

  @override
  FeedStatus get feedStatus => FeedStatus(
        isRunning: _dataSource.isRunning,
        stockCount: _stockCount,
        ticksPerSecondPerStock: _dataSource.ticksPerSecondPerStock,
      );

  @override
  Stream<FeedStatus> watchFeedStatus() => _statuses.stream;

  @override
  void startFeed() => _dataSource.start();

  @override
  void stopFeed() => _dataSource.stop();

  @override
  Either<Failure, Unit> setTickRate(double ticksPerSecondPerStock) {
    if (_dataSource.ticksPerSecondPerStock == null) {
      return const Left(FixedTickRateFailure());
    }
    _dataSource.changeTickRate(ticksPerSecondPerStock);
    _publishStatus();
    return const Right(unit);
  }

  Future<void> dispose() async {
    _disposed = true;
    await _tickSubscription.cancel();
    await _runningSubscription.cancel();
    await _snapshots.close();
    await _statuses.close();
  }

  void _onTick(PriceTick tick) {
    final previous = _latest[tick.symbol];
    if (_disposed || previous == null) {
      return; // unknown instrument: ignore
    }
    _ticksReceived++;
    _latest[tick.symbol] = previous.applyTick(tick);
    _dirty.add(tick.symbol);
    if (!_flushScheduled) {
      _flushScheduled = true;
      _scheduler(_flush);
    }
  }

  void _flush() {
    _flushScheduled = false;
    if (_disposed || _dirty.isEmpty) {
      return;
    }
    final quotes = Map.of(_snapshot.quotes);
    for (final symbol in _dirty) {
      quotes[symbol] = _latest[symbol]!;
    }
    _dirty.clear();
    _snapshot = MarketSnapshot(
      quotes: Map.unmodifiable(quotes),
      revision: _snapshot.revision + 1,
      ticksReceived: _ticksReceived,
    );
    _snapshots.add(_snapshot);
  }

  void _publishStatus() {
    if (!_disposed) {
      _statuses.add(feedStatus);
    }
  }

  void _onFeedError(Object error, StackTrace stackTrace) {
    // Keep the last good prices on screen; a real feed would reconnect here.
    debugPrint('Market feed error: $error');
  }
}
