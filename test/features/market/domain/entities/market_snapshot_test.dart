import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/market_index.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// Every stock at its previous close, with [prices] (symbol → rupees) applied.
MarketSnapshot snapshotWith(Map<String, String> prices) {
  final at = DateTime(2026, 12);
  return MarketSnapshot(
    quotes: {
      for (final stock in StockUniverse.all)
        stock.symbol: switch (prices[stock.symbol]) {
          null => Quote.opening(stock, open: stock.previousClose, at: at),
          final price => Quote.opening(stock, open: stock.previousClose, at: at).applyTick(
              PriceTick(symbol: stock.symbol, price: Money.parse(price), timestamp: at),
            ),
        },
    },
    revision: 1,
    ticksReceived: prices.length,
  );
}

void main() {
  test('top gainers and losers are ordered by change %', () {
    final snapshot = snapshotWith({
      'RELIANCE': '1505.90', // +1.38%
      'HDFCBANK': '1011.45', // +1.30%
      'ITC': '399.25', //       -1.70%
      'INFY': '1517.00', //     -0.45%
    });

    expect(snapshot.topGainers(3).map((q) => q.symbol), ['RELIANCE', 'HDFCBANK']);
    expect(snapshot.topLosers(3).map((q) => q.symbol), ['ITC', 'INFY']);
    expect(snapshot.topGainers(1).map((q) => q.symbol), ['RELIANCE']);
  });

  test('no movers when nothing has moved', () {
    final snapshot = snapshotWith({});

    expect(snapshot.topGainers(3), isEmpty);
    expect(snapshot.topLosers(3), isEmpty);
  });

  test('looks up quotes and LTPs by symbol', () {
    final snapshot = snapshotWith({'TCS': '3150.00'});

    expect(snapshot.ltpOf('TCS'), Money.parse('3150.00'));
    expect(snapshot.quoteOf('INFY').ltp, StockUniverse.bySymbol('INFY').previousClose);
    expect(snapshot.all, hasLength(StockUniverse.all.length));
    expect(() => snapshot.quoteOf('NOPE'), throwsArgumentError);
  });

  test('index levels sit at their base level at the previous close', () {
    final snapshot = snapshotWith({});

    final level = snapshot.levelOf(MarketIndex.broad);
    expect(level.levelHundredths, MarketIndex.broad.baseLevelHundredths);
    expect(level.changeHundredths, 0);
  });

  test('snapshots with the same content are equal', () {
    expect(snapshotWith({'TCS': '3150.00'}), snapshotWith({'TCS': '3150.00'}));
    expect(snapshotWith({'TCS': '3150.00'}), isNot(snapshotWith({'TCS': '3151.00'})));
  });
}
