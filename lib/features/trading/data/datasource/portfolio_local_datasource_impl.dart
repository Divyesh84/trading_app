import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource.dart';
import 'package:trading_app/features/trading/data/models/portfolio_model.dart';

/// Stores the wallet, holdings and order history as one JSON document under
/// one key. One key means one write per trade: there is no moment where the
/// cash has been debited but the holding hasn't been saved.
class PortfolioLocalDataSourceImpl implements PortfolioLocalDataSource {
  const PortfolioLocalDataSourceImpl({required this.store});

  static const String storageKey = 'portfolio.v1';

  final KeyValueStore store;

  /// A corrupt document is moved aside to `<key>.corrupt` (for diagnosis)
  /// and treated as absent, rather than crashing the app.
  @override
  PortfolioModel? load() {
    final raw = store.read(storageKey);
    if (raw == null) {
      return null;
    }
    try {
      return PortfolioModel.fromJson(jsonDecode(raw));
    } on FormatException catch (error) {
      debugPrint('Discarding unreadable portfolio: $error');
      unawaited(store.write('$storageKey.corrupt', raw).catchError((Object _) {}));
      return null;
    }
  }

  @override
  Future<void> save(PortfolioModel portfolio) => store.write(storageKey, jsonEncode(portfolio.toJson()));
}
