import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/core/utils/id_generator.dart';
import 'package:trading_app/core/utils/serial_queue.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

class WatchlistException implements Exception {
  const WatchlistException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Owns the user's watchlists: CRUD, ordering, selection and persistence.
///
/// State changes are applied in memory and published immediately (the UI
/// never waits on disk); saves are queued so they land in order and the
/// last write always reflects the latest state.
class WatchlistController extends ChangeNotifier {
  WatchlistController({
    required WatchlistRepository repository,
    IdGenerator? ids,
  })  : _repository = repository,
        _ids = ids ?? IdGenerator();

  static const int maxWatchlists = 10;
  static const int maxNameLength = 24;

  final WatchlistRepository _repository;
  final IdGenerator _ids;
  final SerialQueue _saves = SerialQueue();

  List<Watchlist> _watchlists = const [];
  String? _selectedId;

  List<Watchlist> get watchlists => _watchlists;

  bool get canCreate => _watchlists.length < maxWatchlists;

  /// The watchlist on screen, or null if the user has none.
  Watchlist? get selected => _byId(_selectedId);

  /// Restores saved watchlists, or seeds two example lists on first launch.
  void load() {
    final snapshot = _repository.load();
    if (snapshot == null) {
      final starter = Watchlist(
        id: _ids.next('WL'),
        name: 'My Watchlist',
        symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'],
      );
      final banks = Watchlist(
        id: _ids.next('WL'),
        name: 'Banks',
        symbols: const ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
      );
      _apply([starter, banks], selectedId: starter.id);
      return;
    }
    _watchlists = snapshot.watchlists;
    _selectedId = _validSelection(snapshot.selectedId);
    notifyListeners();
  }

  /// Returns a user-facing error, or null if [name] is acceptable.
  String? validateName(String name, {String? excludingId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Enter a name';
    if (trimmed.length > maxNameLength) {
      return 'Use at most $maxNameLength characters';
    }
    final taken = _watchlists.any(
      (list) => list.id != excludingId && list.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (taken) return 'You already have a watchlist called "$trimmed"';
    return null;
  }

  Watchlist create(String name) {
    if (!canCreate) {
      throw const WatchlistException('You can have at most $maxWatchlists watchlists');
    }
    final error = validateName(name);
    if (error != null) throw WatchlistException(error);
    final list = Watchlist(id: _ids.next('WL'), name: name.trim(), symbols: const []);
    _apply([..._watchlists, list], selectedId: list.id);
    return list;
  }

  void rename(String id, String name) {
    final list = _require(id);
    final error = validateName(name, excludingId: id);
    if (error != null) throw WatchlistException(error);
    _replace(list.copyWith(name: name.trim()));
  }

  /// Deletes a watchlist and selects its neighbour.
  void delete(String id) {
    final index = _watchlists.indexWhere((list) => list.id == id);
    if (index < 0) return;
    final remaining = [..._watchlists]..removeAt(index);
    final String? nextSelection;
    if (_selectedId != id) {
      nextSelection = _selectedId;
    } else if (remaining.isEmpty) {
      nextSelection = null;
    } else {
      nextSelection = remaining[math.min(index, remaining.length - 1)].id;
    }
    _apply(remaining, selectedId: nextSelection);
  }

  void select(String id) {
    if (_selectedId == id || _byId(id) == null) return;
    _apply(_watchlists, selectedId: id);
  }

  /// Makes [symbols] the contents of the watchlist: symbols already in the
  /// list keep their position, new ones are appended in universe order,
  /// and unticked ones are removed.
  void setSymbols(String id, Set<String> symbols) {
    final list = _require(id);
    final kept = list.symbols.where(symbols.contains);
    final added = StockUniverse.symbols.where(
      (symbol) => symbols.contains(symbol) && !list.contains(symbol),
    );
    _replace(list.copyWith(symbols: [...kept, ...added]));
  }

  void addSymbol(String id, String symbol) {
    final list = _require(id);
    if (!StockUniverse.isKnown(symbol) || list.contains(symbol)) return;
    _replace(list.copyWith(symbols: [...list.symbols, symbol]));
  }

  /// Inserts [symbol] at [index] (used to undo a removal).
  void insertSymbol(String id, String symbol, int index) {
    final list = _require(id);
    if (!StockUniverse.isKnown(symbol) || list.contains(symbol)) return;
    final symbols = [...list.symbols];
    symbols.insert(math.max(0, math.min(index, symbols.length)), symbol);
    _replace(list.copyWith(symbols: symbols));
  }

  void removeSymbol(String id, String symbol) {
    final list = _require(id);
    if (!list.contains(symbol)) return;
    _replace(list.copyWith(symbols: list.symbols.where((s) => s != symbol)));
  }

  /// Moves the item at [oldIndex] so that it ends up at [newIndex]
  /// (`ReorderableListView.onReorderItem` semantics: the index after the
  /// move, already adjusted for the item's removal from its old slot).
  void reorder(String id, int oldIndex, int newIndex) {
    final list = _require(id);
    final symbols = [...list.symbols];
    if (oldIndex < 0 || oldIndex >= symbols.length) return;
    final target = math.max(0, math.min(newIndex, symbols.length - 1));
    if (target == oldIndex) return;
    final moved = symbols.removeAt(oldIndex);
    symbols.insert(target, moved);
    _replace(list.copyWith(symbols: symbols));
  }

  /// Moves the watchlist at [oldIndex] so that it ends up at [newIndex]
  /// (`onReorderItem` semantics), which is the order of the tabs. The
  /// selected watchlist stays selected.
  void reorderWatchlists(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _watchlists.length) return;
    final target = math.max(0, math.min(newIndex, _watchlists.length - 1));
    if (target == oldIndex) return;
    final lists = [..._watchlists];
    final moved = lists.removeAt(oldIndex);
    lists.insert(target, moved);
    _apply(lists, selectedId: _selectedId);
  }

  /// Completes once every queued save has been attempted.
  @visibleForTesting
  Future<void> flushPendingSaves() => _saves.run(() async {});

  Watchlist? _byId(String? id) {
    if (id == null) return null;
    for (final list in _watchlists) {
      if (list.id == id) return list;
    }
    return null;
  }

  Watchlist _require(String id) =>
      _byId(id) ?? (throw WatchlistException('Watchlist $id no longer exists'));

  String? _validSelection(String? id) =>
      _byId(id)?.id ?? (_watchlists.isEmpty ? null : _watchlists.first.id);

  void _replace(Watchlist updated) {
    _apply([
      for (final list in _watchlists) list.id == updated.id ? updated : list,
    ], selectedId: _selectedId);
  }

  void _apply(List<Watchlist> watchlists, {required String? selectedId}) {
    _watchlists = List.unmodifiable(watchlists);
    _selectedId = _validSelection(selectedId);
    notifyListeners();
    unawaited(_persist());
  }

  Future<void> _persist() => _saves.run(() async {
        try {
          await _repository.save(
            WatchlistSnapshot(watchlists: _watchlists, selectedId: _selectedId),
          );
        } on StorageException catch (error) {
          // The in-memory state stays correct; the next change retries the
          // save with the full state.
          debugPrint('Could not save watchlists: $error');
        }
      });
}
