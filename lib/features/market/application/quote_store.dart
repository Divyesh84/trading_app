import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'package:trading_app/features/market/data/market_data_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';

/// Schedules [flush] to run soon. In the app this is "at the start of the
/// next frame"; tests can run it synchronously or capture it.
typedef FlushScheduler = void Function(VoidCallback flush);

void _flushOnNextFrame(VoidCallback flush) {
  SchedulerBinding.instance.scheduleFrameCallback((_) => flush());
}

/// The single source of truth for prices.
///
/// The store is the only subscriber to the [MarketDataFeed]. It keeps two
/// views of every instrument:
///
/// * [latest]: updated synchronously on every tick. Orders execute against
///   this, so a market order always fills at the true last traded price.
/// * [listenable]: what the UI binds to. These are updated in a batch at
///   most once per frame ("conflation"). However fast the feed runs (the
///   stress setting is 500 ticks/s), each instrument causes at most one
///   rebuild per frame, and only the widgets bound to an instrument that
///   actually changed are rebuilt.
///
/// Every screen reads from the same per-symbol notifier, so two watchlists
/// containing the same stock always show identical prices, and a screen
/// that is rebuilt after navigation always starts from the current price.
class QuoteStore {
  QuoteStore({
    required MarketDataFeed feed,
    required List<Stock> stocks,
    FlushScheduler? scheduler,
    DateTime Function()? clock,
  })  : _feed = feed,
        _scheduler = scheduler ?? _flushOnNextFrame {
    final now = (clock ?? DateTime.now)();
    final opening = feed.openingPrices;
    for (final stock in stocks) {
      final quote = Quote.opening(
        stock,
        open: opening[stock.symbol] ?? stock.previousClose,
        at: now,
      );
      _latest[stock.symbol] = quote;
      _notifiers[stock.symbol] = ValueNotifier<Quote>(quote);
    }
    _subscription = feed.ticks.listen(_onTick, onError: _onFeedError);
  }

  final MarketDataFeed _feed;
  final FlushScheduler _scheduler;
  final Map<String, Quote> _latest = {};
  final Map<String, ValueNotifier<Quote>> _notifiers = {};
  final Set<String> _dirty = <String>{};
  final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  late final StreamSubscription<PriceTick> _subscription;
  bool _flushScheduled = false;
  bool _disposed = false;
  int _ticksReceived = 0;

  /// Whether the feed is delivering prices. Orders are refused when not.
  ValueListenable<bool> get isLive => _feed.isRunning;

  /// Incremented once per flush in which any quote changed. Aggregates
  /// (market breadth, portfolio totals, sort order) listen to this instead
  /// of subscribing to every symbol.
  ValueListenable<int> get revision => _revision;

  Iterable<String> get symbols => _notifiers.keys;

  /// Total ticks received since start (for the measured-rate readout).
  int get ticksReceived => _ticksReceived;

  /// The UI-facing, frame-conflated quote for [symbol].
  ValueListenable<Quote> listenable(String symbol) =>
      _notifiers[symbol] ??
      (throw ArgumentError.value(symbol, 'symbol', 'Unknown instrument'));

  /// The quote currently on screen for [symbol].
  Quote displayed(String symbol) => listenable(symbol).value;

  /// The most recent quote for [symbol], including ticks not yet painted.
  Quote latest(String symbol) =>
      _latest[symbol] ??
      (throw ArgumentError.value(symbol, 'symbol', 'Unknown instrument'));

  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
    _revision.dispose();
  }

  void _onTick(PriceTick tick) {
    final previous = _latest[tick.symbol];
    if (_disposed || previous == null) return; // unknown instrument: ignore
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
    if (_disposed || _dirty.isEmpty) return;
    final changed = _dirty.toList(growable: false);
    _dirty.clear();
    for (final symbol in changed) {
      _notifiers[symbol]!.value = _latest[symbol]!;
    }
    _revision.value++;
  }

  void _onFeedError(Object error, StackTrace stackTrace) {
    // Keep the last good prices on screen; a real feed would reconnect here.
    debugPrint('Market feed error: $error');
  }
}
