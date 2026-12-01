import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';

/// Persists the wallet, holdings and order history as a single JSON
/// document. One key means one write per trade: there is no window where
/// the cash has been debited but the holding hasn't been saved.
class PortfolioRepository {
  PortfolioRepository(this._store);

  static const String storageKey = 'portfolio.v1';
  static const int _schemaVersion = 1;

  final KeyValueStore _store;

  /// The saved portfolio, or null if there is none (or it is unreadable,
  /// in which case it is moved aside to `<key>.corrupt`).
  Portfolio? load() {
    final raw = _store.read(storageKey);
    if (raw == null) return null;
    try {
      return Portfolio.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (error) {
      debugPrint('Discarding unreadable portfolio: $error');
      unawaited(
        _store.write('$storageKey.corrupt', raw).catchError((Object _) {}),
      );
      return null;
    }
  }

  Future<void> save(Portfolio portfolio) => _store.write(
        storageKey,
        jsonEncode({'version': _schemaVersion, ...portfolio.toJson()}),
      );
}
