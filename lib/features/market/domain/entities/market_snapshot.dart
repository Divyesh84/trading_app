import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/market_index.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';

/// Every stock's quote at one moment: what the screens show.
///
/// A new snapshot is published at most once per frame. Quotes of stocks
/// that didn't tick are carried over as the *same* objects, so a widget
/// watching one stock can tell in O(1) that its quote didn't change.
class MarketSnapshot extends Equatable {
  const MarketSnapshot({
    required this.quotes,
    required this.revision,
    required this.ticksReceived,
  });

  /// A snapshot with no stocks, used only as a fallback.
  static const MarketSnapshot empty = MarketSnapshot(quotes: {}, revision: 0, ticksReceived: 0);

  /// Quotes by symbol, in the order the stocks are listed.
  final Map<String, Quote> quotes;

  /// Incremented each time a new snapshot is published.
  final int revision;

  /// Ticks received since the feed started (for the measured-rate readout).
  final int ticksReceived;

  Iterable<Quote> get all => quotes.values;

  Quote quoteOf(String symbol) =>
      quotes[symbol] ?? (throw ArgumentError.value(symbol, 'symbol', 'Unknown instrument'));

  Money ltpOf(String symbol) => quoteOf(symbol).ltp;

  IndexLevel levelOf(MarketIndex index) => index.levelOf(
        ltpOf: ltpOf,
        previousCloseOf: (symbol) => quoteOf(symbol).previousClose,
      );

  /// Up to [count] stocks that are up on the day, biggest change % first.
  List<Quote> topGainers(int count) =>
      _byChangePercent().where((quote) => quote.change.isPositive).take(count).toList();

  /// Up to [count] stocks that are down on the day, biggest fall first.
  List<Quote> topLosers(int count) =>
      _byChangePercent().reversed.where((quote) => quote.change.isNegative).take(count).toList();

  /// Highest change % first; ties broken by symbol so the order is stable.
  List<Quote> _byChangePercent() => [...all]
    ..sort((a, b) {
      final byPercent = b.changePercent.compareTo(a.changePercent);
      return byPercent != 0 ? byPercent : a.symbol.compareTo(b.symbol);
    });

  @override
  List<Object> get props => [revision, ticksReceived, quotes];
}
