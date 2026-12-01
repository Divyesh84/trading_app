import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/core/utils/serial_queue.dart';
import 'package:trading_app/features/watchlist/data/datasource/watchlist_local_datasource.dart';
import 'package:trading_app/features/watchlist/data/models/watchlist_model.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Keeps the watchlists in memory and saves every change in the background.
///
/// Changes are published immediately (the UI never waits on disk). Saves
/// are queued so they land in order and the last write always holds the
/// latest state; a failed save is logged and the next change saves the full
/// state again.
class WatchlistRepositoryImpl implements WatchlistRepository {
  /// Loads the saved watchlists, or creates and saves the starter lists on
  /// first launch (or when the save is unreadable).
  WatchlistRepositoryImpl({
    required WatchlistLocalDataSource localDataSource,
    required IdGenerator idGenerator,
  }) : _localDataSource = localDataSource {
    final saved = localDataSource.load();
    if (saved != null) {
      _watchlists = saved.toEntity();
    } else {
      _watchlists = WatchlistCollection.starter(newId: () => idGenerator.next('WL'));
      unawaited(_persist());
    }
  }

  final WatchlistLocalDataSource _localDataSource;
  final SerialQueue _saves = SerialQueue();
  final StreamController<WatchlistCollection> _changes = StreamController<WatchlistCollection>.broadcast(sync: true);
  late WatchlistCollection _watchlists;

  @override
  WatchlistCollection get watchlists => _watchlists;

  @override
  Stream<WatchlistCollection> watchWatchlists() => _changes.stream;

  @override
  void save(WatchlistCollection watchlists) {
    _watchlists = watchlists;
    if (!_changes.isClosed) {
      _changes.add(watchlists);
    }
    unawaited(_persist());
  }

  /// Completes once every queued save has been attempted.
  @visibleForTesting
  Future<void> flushPendingSaves() => _saves.run(() async {});

  Future<void> dispose() async {
    await flushPendingSaves();
    await _changes.close();
  }

  Future<void> _persist() => _saves.run(() async {
        try {
          await _localDataSource.save(WatchlistCollectionModel.fromEntity(_watchlists));
        } on StorageException catch (error) {
          // The in-memory state stays correct; the next change retries the
          // save with the full state.
          debugPrint('Could not save watchlists: $error');
        }
      });
}
