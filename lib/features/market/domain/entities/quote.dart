import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// The current state of one instrument for the trading day.
class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.open,
    required this.high,
    required this.low,
    required this.updatedAt,
    this.tickCount = 0,
  });

  factory Quote.opening(Stock stock, {required Money open, required DateTime at}) => Quote(
        symbol: stock.symbol,
        ltp: open,
        previousClose: stock.previousClose,
        open: open,
        high: open,
        low: open,
        updatedAt: at,
      );

  final String symbol;

  /// Last traded price.
  final Money ltp;
  final Money previousClose;
  final Money open;
  final Money high;
  final Money low;
  final DateTime updatedAt;

  /// Number of ticks applied today (useful for diagnostics and tests).
  final int tickCount;

  /// Change since the previous close.
  Money get change => ltp - previousClose;

  Percent get changePercent => Percent.ratio(change, previousClose);

  Quote applyTick(PriceTick tick) => Quote(
        symbol: symbol,
        ltp: tick.price,
        previousClose: previousClose,
        open: open,
        high: tick.price > high ? tick.price : high,
        low: tick.price < low ? tick.price : low,
        updatedAt: tick.timestamp,
        tickCount: tickCount + 1,
      );

  @override
  List<Object> get props => [symbol, ltp, previousClose, open, high, low, updatedAt, tickCount];
}
