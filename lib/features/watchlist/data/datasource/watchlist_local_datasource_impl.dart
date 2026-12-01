import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/watchlist/data/datasource/watchlist_local_datasource.dart';
import 'package:trading_app/features/watchlist/data/models/watchlist_model.dart';

/// Stores all watchlists as one JSON document under one key.
class WatchlistLocalDataSourceImpl implements WatchlistLocalDataSource {
  const WatchlistLocalDataSourceImpl({required this.store});

  static const String storageKey = 'watchlists.v1';

  final KeyValueStore store;

  /// A corrupt document is moved aside to `<key>.corrupt` (for diagnosis)
  /// and treated as absent, rather than crashing the app.
  @override
  WatchlistCollectionModel? load() {
    final raw = store.read(storageKey);
    if (raw == null) {
      return null;
    }
    try {
      return WatchlistCollectionModel.fromJson(jsonDecode(raw));
    } on FormatException catch (error) {
      debugPrint('Discarding unreadable watchlists: $error');
      unawaited(store.write('$storageKey.corrupt', raw).catchError((Object _) {}));
      return null;
    }
  }

  @override
  Future<void> save(WatchlistCollectionModel watchlists) =>
      store.write(storageKey, jsonEncode(watchlists.toJson()));
}
