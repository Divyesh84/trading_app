import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';

/// NSE equities trade in steps of ₹0.05; the mock feed keeps every price on
/// this grid.
const int kTickSizePaise = 5;

class Stock extends Equatable {
  const Stock({
    required this.symbol,
    required this.name,
    required this.previousClose,
  });

  final String symbol;
  final String name;

  /// Yesterday's close: the reference for the day's change and change %.
  final Money previousClose;

  @override
  List<Object> get props => [symbol, name, previousClose];
}

/// The fixed set of instruments the app trades.
abstract final class StockUniverse {
  static const List<Stock> all = [
    Stock(symbol: 'RELIANCE', name: 'Reliance Industries', previousClose: Money.paise(148540)),
    Stock(symbol: 'TCS', name: 'Tata Consultancy Services', previousClose: Money.paise(314560)),
    Stock(symbol: 'INFY', name: 'Infosys', previousClose: Money.paise(152385)),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank', previousClose: Money.paise(99850)),
    Stock(symbol: 'ICICIBANK', name: 'ICICI Bank', previousClose: Money.paise(139270)),
    Stock(symbol: 'SBIN', name: 'State Bank of India', previousClose: Money.paise(96520)),
    Stock(symbol: 'ITC', name: 'ITC', previousClose: Money.paise(40615)),
    Stock(symbol: 'LT', name: 'Larsen & Toubro', previousClose: Money.paise(398530)),
    Stock(symbol: 'BHARTIARTL', name: 'Bharti Airtel', previousClose: Money.paise(208490)),
    Stock(symbol: 'AXISBANK', name: 'Axis Bank', previousClose: Money.paise(122645)),
  ];

  static final Map<String, Stock> _bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static List<String> get symbols => [for (final stock in all) stock.symbol];

  static bool isKnown(String symbol) => _bySymbol.containsKey(symbol);

  static Stock? tryBySymbol(String symbol) => _bySymbol[symbol];

  static Stock bySymbol(String symbol) =>
      _bySymbol[symbol] ??
      (throw ArgumentError.value(symbol, 'symbol', 'Unknown instrument'));
}
