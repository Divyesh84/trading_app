import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

/// How a [Holding] is stored:
/// `{"symbol": "TCS", "quantity": 10, "investedPaise": 3145600}`.
class HoldingModel {
  const HoldingModel({required this.symbol, required this.quantity, required this.investedPaise});

  factory HoldingModel.fromEntity(Holding holding) => HoldingModel(
        symbol: holding.symbol,
        quantity: holding.quantity,
        investedPaise: holding.invested.paise,
      );

  /// Throws a [FormatException] for anything that isn't a possible holding.
  factory HoldingModel.fromJson(Object? json) {
    if (json case {
          'symbol': final String symbol,
          'quantity': final int quantity,
          'investedPaise': final int investedPaise,
        } when quantity > 0 && investedPaise >= 0) {
      return HoldingModel(symbol: symbol, quantity: quantity, investedPaise: investedPaise);
    }
    throw FormatException('Not a valid holding', json);
  }

  final String symbol;
  final int quantity;
  final int investedPaise;

  Holding toEntity() => Holding(symbol: symbol, quantity: quantity, invested: Money.paise(investedPaise));

  Map<String, Object?> toJson() => {'symbol': symbol, 'quantity': quantity, 'investedPaise': investedPaise};
}

/// How an executed [Order] is stored. Times are saved in UTC and read back
/// in local time.
class OrderModel {
  const OrderModel({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.placedAt,
    this.realizedPnlPaise,
  });

  factory OrderModel.fromEntity(Order order) => OrderModel(
        id: order.id,
        symbol: order.symbol,
        side: order.side,
        quantity: order.quantity,
        pricePaise: order.price.paise,
        placedAt: order.placedAt,
        realizedPnlPaise: order.realizedPnl?.paise,
      );

  /// Throws a [FormatException] for anything that isn't a possible order.
  factory OrderModel.fromJson(Object? json) {
    if (json case {
          'id': final String id,
          'symbol': final String symbol,
          'side': final String sideName,
          'quantity': final int quantity,
          'pricePaise': final int pricePaise,
          'placedAt': final String placedAtText,
        } && final Map<Object?, Object?> map when quantity > 0 && pricePaise > 0) {
      final side = OrderSide.values.asNameMap()[sideName];
      final placedAt = DateTime.tryParse(placedAtText);
      final realized = map['realizedPnlPaise'];
      if (side != null && placedAt != null && (realized == null || realized is int)) {
        return OrderModel(
          id: id,
          symbol: symbol,
          side: side,
          quantity: quantity,
          pricePaise: pricePaise,
          placedAt: placedAt.toLocal(),
          realizedPnlPaise: realized as int?,
        );
      }
    }
    throw FormatException('Not a valid order', json);
  }

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final int pricePaise;
  final DateTime placedAt;
  final int? realizedPnlPaise;

  Order toEntity() => Order(
        id: id,
        symbol: symbol,
        side: side,
        quantity: quantity,
        price: Money.paise(pricePaise),
        placedAt: placedAt,
        realizedPnl: realizedPnlPaise == null ? null : Money.paise(realizedPnlPaise!),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'pricePaise': pricePaise,
        'placedAt': placedAt.toUtc().toIso8601String(),
        'realizedPnlPaise': realizedPnlPaise,
      };
}

/// How the whole [Portfolio] is stored: one versioned document, so a trade
/// (cash, holding and order record together) is saved all-or-nothing.
class PortfolioModel {
  const PortfolioModel({required this.cashPaise, required this.holdings, required this.orders});

  factory PortfolioModel.fromEntity(Portfolio portfolio) => PortfolioModel(
        cashPaise: portfolio.cash.paise,
        holdings: [for (final holding in portfolio.holdings.values) HoldingModel.fromEntity(holding)],
        orders: [for (final order in portfolio.orders) OrderModel.fromEntity(order)],
      );

  /// Throws a [FormatException] if [json] isn't a saved portfolio. Holdings
  /// in stocks the market no longer lists are dropped; their orders stay in
  /// the history.
  factory PortfolioModel.fromJson(Object? json) {
    if (json case {
          'cashPaise': final int cashPaise,
          'holdings': final List<Object?> holdings,
          'orders': final List<Object?> orders,
        } when cashPaise >= 0) {
      return PortfolioModel(
        cashPaise: cashPaise,
        holdings: [
          for (final entry in holdings) HoldingModel.fromJson(entry),
        ].where((holding) => StockUniverse.isKnown(holding.symbol)).toList(),
        orders: [for (final entry in orders) OrderModel.fromJson(entry)],
      );
    }
    throw FormatException('Not a saved portfolio', json);
  }

  static const int schemaVersion = 1;

  final int cashPaise;

  /// In the order they were first bought.
  final List<HoldingModel> holdings;

  /// Newest first.
  final List<OrderModel> orders;

  Portfolio toEntity() => Portfolio(
        cash: Money.paise(cashPaise),
        holdings: {for (final holding in holdings) holding.symbol: holding.toEntity()},
        orders: [for (final order in orders) order.toEntity()],
      );

  Map<String, Object?> toJson() => {
        'version': schemaVersion,
        'cashPaise': cashPaise,
        'holdings': [for (final holding in holdings) holding.toJson()],
        'orders': [for (final order in orders) order.toJson()],
      };
}
