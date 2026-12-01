import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/data/models/portfolio_model.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

import '../../../../support/trading_fixtures.dart';

/// Encodes and decodes [json] the way storage does.
Object? stored(Object? json) => jsonDecode(jsonEncode(json));

void main() {
  test('a portfolio survives a round trip through JSON', () {
    final json = stored(PortfolioModel.fromEntity(tradedPortfolio).toJson());

    expect(PortfolioModel.fromJson(json).toEntity(), tradedPortfolio);
  });

  test('is stored as one versioned document', () {
    final json = PortfolioModel.fromEntity(tradedPortfolio).toJson();

    expect(json['version'], PortfolioModel.schemaVersion);
    expect(json['cashPaise'], tradedPortfolio.cash.paise);
    expect(json['holdings'], [
      {'symbol': 'TCS', 'quantity': 6, 'investedPaise': 1887360},
    ]);
    expect((json['orders']! as List<Object?>).first, {
      'id': 'ORD-2',
      'symbol': 'TCS',
      'side': 'sell',
      'quantity': 4,
      'pricePaise': 315000,
      'placedAt': tcsSell.placedAt.toUtc().toIso8601String(),
      'realizedPnlPaise': 1760,
    });
  });

  test('reads a save made by an earlier version of the app', () {
    const saved = '''
      {"version": 1, "cashPaise": 99685440,
       "holdings": [{"symbol": "TCS", "quantity": 1, "investedPaise": 314560}],
       "orders": [{"id": "ORD-1", "symbol": "TCS", "side": "buy", "quantity": 1, "pricePaise": 314560,
                   "placedAt": "2026-11-30T04:30:00.000Z", "realizedPnlPaise": null}]}
    ''';

    final portfolio = PortfolioModel.fromJson(jsonDecode(saved)).toEntity();

    expect(portfolio.cash, rs('996854.40'));
    expect(portfolio.holdings['TCS']!.invested, rs('3145.60'));
    expect(portfolio.orders.single.placedAt, DateTime.utc(2026, 11, 30, 4, 30).toLocal());
    expect(portfolio.orders.single.realizedPnl, isNull);
  });

  test('drops holdings in stocks no longer listed but keeps their orders', () {
    final json = stored(PortfolioModel.fromEntity(tradedPortfolio).toJson())! as Map<String, Object?>;
    (json['holdings']! as List<Object?>).add({'symbol': 'GONE', 'quantity': 1, 'investedPaise': 100});

    final portfolio = PortfolioModel.fromJson(json).toEntity();

    expect(portfolio.holdings.keys, ['TCS']);
    expect(portfolio.orders, hasLength(2));
  });

  group('rejects impossible values', () {
    Map<String, Object?> order([Map<String, Object?> changes = const {}]) => {
          'id': 'ORD-1',
          'symbol': 'TCS',
          'side': 'buy',
          'quantity': 1,
          'pricePaise': 100,
          'placedAt': '2026-11-30T04:30:00.000Z',
          ...changes,
        };

    test('in a holding', () {
      expect(() => HoldingModel.fromJson({'symbol': 'TCS', 'quantity': 0, 'investedPaise': 100}), throwsFormatException);
      expect(() => HoldingModel.fromJson({'symbol': 'TCS', 'quantity': 1, 'investedPaise': -1}), throwsFormatException);
      expect(() => HoldingModel.fromJson({'symbol': 'TCS', 'quantity': '1', 'investedPaise': 1}), throwsFormatException);
    });

    test('in an order', () {
      expect(OrderModel.fromJson(order()).toEntity().symbol, 'TCS', reason: 'the valid baseline');
      for (final changes in <Map<String, Object?>>[
        {'quantity': 0},
        {'pricePaise': 0},
        {'side': 'short'},
        {'placedAt': 'yesterday'},
        {'realizedPnlPaise': '12'},
        {'id': null},
      ]) {
        expect(() => OrderModel.fromJson(order(changes)), throwsFormatException, reason: '$changes');
      }
    });

    test('in the portfolio', () {
      expect(
        () => PortfolioModel.fromJson({'cashPaise': -1, 'holdings': <Object?>[], 'orders': <Object?>[]}),
        throwsFormatException,
      );
      expect(() => PortfolioModel.fromJson({'cashPaise': 0}), throwsFormatException);
      expect(() => PortfolioModel.fromJson('not a map'), throwsFormatException);
    });
  });

  test('the starting wallet round-trips too', () {
    final json = stored(PortfolioModel.fromEntity(Portfolio.initial()).toJson());

    expect(PortfolioModel.fromJson(json).toEntity(), Portfolio.initial());
  });
}
