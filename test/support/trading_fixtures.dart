import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

Money rs(String rupees) => Money.parse(rupees);

/// A quote for [symbol] that opened, and still stands, at [price].
Quote quoteAt(String symbol, String price) =>
    Quote.opening(StockUniverse.bySymbol(symbol), open: rs(price), at: DateTime(2026, 12));

/// Bought 10 TCS at 3,145.60.
final Order tcsBuy = Order(
  id: 'ORD-1',
  symbol: 'TCS',
  side: OrderSide.buy,
  quantity: 10,
  price: rs('3145.60'),
  placedAt: DateTime(2026, 11, 30, 10),
);

/// Sold 4 of them at 3,150.00.
final Order tcsSell = Order(
  id: 'ORD-2',
  symbol: 'TCS',
  side: OrderSide.sell,
  quantity: 4,
  price: rs('3150.00'),
  placedAt: DateTime(2026, 11, 30, 11),
  realizedPnl: rs('17.60'),
);

/// After [tcsBuy] and [tcsSell]: 6 TCS left, ₹9,81,144.00 cash.
final Portfolio tradedPortfolio = Portfolio(
  cash: Portfolio.initialCash - rs('31456.00') + rs('12600.00'),
  holdings: {'TCS': Holding(symbol: 'TCS', quantity: 6, invested: rs('18873.60'))},
  orders: [tcsSell, tcsBuy],
);
