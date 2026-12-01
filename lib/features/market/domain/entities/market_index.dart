import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';

/// A simulated, equal-weighted index over some of the app's instruments,
/// shown in the header strip the way broker apps show NIFTY and SENSEX.
///
/// The level is `baseLevel × mean(LTP ÷ previous close)`, computed in
/// integer hundredths of a point (one rounding step per constituent), so it
/// moves exactly with the same feed as every other price in the app.
class MarketIndex extends Equatable {
  const MarketIndex({
    required this.name,
    required this.symbols,
    required this.baseLevelHundredths,
  });

  static const MarketIndex broad = MarketIndex(
    name: '021 INDEX',
    symbols: [
      'RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK',
      'SBIN', 'ITC', 'LT', 'BHARTIARTL', 'AXISBANK',
    ],
    baseLevelHundredths: 1845000, // 18,450.00 at previous close
  );

  static const MarketIndex banks = MarketIndex(
    name: '021 BANK',
    symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
    baseLevelHundredths: 4621000, // 46,210.00 at previous close
  );

  static const List<MarketIndex> all = [broad, banks];

  final String name;
  final List<String> symbols;

  /// The index level at the previous close, in hundredths of a point.
  final int baseLevelHundredths;

  IndexLevel levelOf({
    required Money Function(String symbol) ltpOf,
    required Money Function(String symbol) previousCloseOf,
  }) {
    const scale = 1000000; // ratios in millionths
    var ratioSum = 0;
    for (final symbol in symbols) {
      ratioSum += roundedDivision(ltpOf(symbol).paise * scale, previousCloseOf(symbol).paise);
    }
    final level = roundedDivision(baseLevelHundredths * ratioSum, symbols.length * scale);
    return IndexLevel(levelHundredths: level, previousCloseHundredths: baseLevelHundredths);
  }

  @override
  List<Object> get props => [name, symbols, baseLevelHundredths];
}

class IndexLevel extends Equatable {
  const IndexLevel({required this.levelHundredths, required this.previousCloseHundredths});

  final int levelHundredths;
  final int previousCloseHundredths;

  int get changeHundredths => levelHundredths - previousCloseHundredths;

  Percent get changePercent => Percent.basisPoints(
        roundedDivision(changeHundredths * 10000, previousCloseHundredths),
      );

  @override
  List<Object> get props => [levelHundredths, previousCloseHundredths];
}
