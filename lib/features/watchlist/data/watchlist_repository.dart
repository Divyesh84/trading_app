import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

/// Persists all watchlists as one JSON document under one key, so a save is
/// all-or-nothing.
class WatchlistRepository {
  WatchlistRepository(this._store);

  static const String storageKey = 'watchlists.v1';
  static const int _schemaVersion = 1;

  final KeyValueStore _store;

  /// The saved watchlists, or null on first launch.
  ///
  /// A corrupt document is moved aside to `<key>.corrupt` (for diagnosis)
  /// and treated as absent rather than crashing the app.
  WatchlistSnapshot? load() {
    final raw = _store.read(storageKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      final lists = (json['watchlists'] as List<Object?>)
          .map((entry) => Watchlist.fromJson(entry as Map<String, Object?>));
      return WatchlistSnapshot(
        watchlists: lists,
        selectedId: json['selectedId'] as String?,
      );
    } catch (error) {
      debugPrint('Discarding unreadable watchlists: $error');
      unawaited(
        _store.write('$storageKey.corrupt', raw).catchError((Object _) {}),
      );
      return null;
    }
  }

  Future<void> save(WatchlistSnapshot snapshot) => _store.write(
        storageKey,
        jsonEncode({
          'version': _schemaVersion,
          'selectedId': snapshot.selectedId,
          'watchlists': [for (final list in snapshot.watchlists) list.toJson()],
        }),
      );
}
