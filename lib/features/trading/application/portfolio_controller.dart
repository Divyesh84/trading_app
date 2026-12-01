import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/core/utils/serial_queue.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rejection.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';
import 'package:trading_app/features/trading/domain/portfolio_engine.dart';

/// Places orders against the in-memory wallet and owns the [Portfolio].
class PortfolioController extends ChangeNotifier {
  PortfolioController({
    required PortfolioRepository repository,
    required QuoteStore quotes,
    IdGenerator? ids,
    DateTime Function()? clock,
  })  : _repository = repository,
        _quotes = quotes,
        _ids = ids ?? IdGenerator(),
        _clock = clock ?? DateTime.now;

  final PortfolioRepository _repository;
  final QuoteStore _quotes;
  final IdGenerator _ids;
  final DateTime Function() _clock;
  final SerialQueue _queue = SerialQueue();

  Portfolio _portfolio = Portfolio.initial();

  Portfolio get portfolio => _portfolio;

  void load() {
    _portfolio = _repository.load() ?? Portfolio.initial();
    notifyListeners();
  }

  /// Places a market order and returns the fill.
  ///
  /// The order executes at the last traded price at the moment it is
  /// processed: read from [QuoteStore.latest], not the possibly
  /// frame-old price on screen. Orders are processed strictly one at a time,
  /// and the new portfolio is published only after it has been saved.
  ///
  /// Throws an [OrderRejection] if the order can't be placed.
  Future<Order> placeMarketOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) {
    return _queue.run(() async {
      if (!StockUniverse.isKnown(symbol)) throw UnknownInstrument(symbol);
      if (!_quotes.isLive.value) throw const FeedUnavailable();

      final result = PortfolioEngine.execute(
        _portfolio,
        orderId: _ids.next('ORD'),
        symbol: symbol,
        side: side,
        quantity: quantity,
        price: _quotes.latest(symbol).ltp,
        at: _clock(),
      );
      final filled = switch (result) {
        OrderFilled fill => fill,
        OrderRejected(:final reason) => throw reason,
      };

      try {
        await _repository.save(filled.portfolio);
      } on StorageException catch (error) {
        debugPrint('Order not saved, rolling back: $error');
        throw const OrderNotSaved();
      }
      _portfolio = filled.portfolio;
      notifyListeners();
      return filled.order;
    });
  }

  /// Restores the starting wallet and clears holdings and order history.
  Future<void> reset() {
    return _queue.run(() async {
      final fresh = Portfolio.initial();
      await _repository.save(fresh);
      _portfolio = fresh;
      notifyListeners();
    });
  }
}
