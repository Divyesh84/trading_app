import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import 'package:trading_app/core/utils/list_reorder.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';

/// All of the user's watchlists, in tab order, and which one is open.
///
/// Holds the feature's rules (name validation, the list limit, which list
/// is selected after a delete) as pure functions that return a new
/// collection, so they are tested without any UI or storage.
class WatchlistCollection extends Equatable {
  /// [selectedId] falls back to the first list when it doesn't match one,
  /// and is null only when there are no lists.
  WatchlistCollection({required Iterable<Watchlist> watchlists, String? selectedId})
      : this._(List.unmodifiable(watchlists), selectedId);

  WatchlistCollection._(this.watchlists, String? selectedId)
      : selectedId = _validSelection(watchlists, selectedId);

  /// The two example lists shown on first launch.
  factory WatchlistCollection.starter({required String Function() newId}) {
    final mine = Watchlist(
      id: newId(),
      name: 'My Watchlist',
      symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'],
    );
    final banks = Watchlist(
      id: newId(),
      name: 'Banks',
      symbols: const ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
    );
    return WatchlistCollection(watchlists: [mine, banks], selectedId: mine.id);
  }

  static final WatchlistCollection empty = WatchlistCollection(watchlists: const []);

  static const int maxWatchlists = 10;
  static const int maxNameLength = 24;

  final List<Watchlist> watchlists;
  final String? selectedId;

  /// The watchlist on screen, or null if the user has none.
  Watchlist? get selected => byId(selectedId);

  bool get canCreate => watchlists.length < maxWatchlists;

  Watchlist? byId(String? id) {
    for (final list in watchlists) {
      if (list.id == id) {
        return list;
      }
    }
    return null;
  }

  /// Why [name] can't be used, or null if it can. When renaming, pass the
  /// list's own id as [excludingId] so keeping its name isn't a duplicate.
  WatchlistNameFailure? validateName(String name, {String? excludingId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const EmptyWatchlistName();
    }
    if (trimmed.length > maxNameLength) {
      return const WatchlistNameTooLong(maxNameLength);
    }
    final taken = watchlists.any(
      (list) => list.id != excludingId && list.name.toLowerCase() == trimmed.toLowerCase(),
    );
    return taken ? DuplicateWatchlistName(trimmed) : null;
  }

  /// Adds [list] at the end and opens it.
  WatchlistCollection withAdded(Watchlist list) =>
      WatchlistCollection(watchlists: [...watchlists, list], selectedId: list.id);

  /// Replaces the list with [list]'s id.
  WatchlistCollection withReplaced(Watchlist list) => WatchlistCollection(
        watchlists: [for (final current in watchlists) if (current.id == list.id) list else current],
        selectedId: selectedId,
      );

  /// Removes the list with [id]. If it was open, its neighbour opens.
  WatchlistCollection without(String id) {
    final index = watchlists.indexWhere((list) => list.id == id);
    if (index < 0) {
      return this;
    }
    final remaining = [...watchlists]..removeAt(index);
    final String? nextSelection;
    if (selectedId != id) {
      nextSelection = selectedId;
    } else if (remaining.isEmpty) {
      nextSelection = null;
    } else {
      nextSelection = remaining[math.min(index, remaining.length - 1)].id;
    }
    return WatchlistCollection(watchlists: remaining, selectedId: nextSelection);
  }

  /// Opens the list with [id] (ignored if there is none).
  WatchlistCollection withSelected(String id) =>
      byId(id) == null ? this : WatchlistCollection(watchlists: watchlists, selectedId: id);

  /// Moves a list (tab) with `onReorderItem` semantics; the open list stays
  /// open.
  WatchlistCollection withListMoved(int oldIndex, int newIndex) {
    final moved = moveItem(watchlists, oldIndex, newIndex);
    return moved == null ? this : WatchlistCollection(watchlists: moved, selectedId: selectedId);
  }

  static String? _validSelection(List<Watchlist> watchlists, String? id) {
    if (watchlists.any((list) => list.id == id)) {
      return id;
    }
    return watchlists.isEmpty ? null : watchlists.first.id;
  }

  @override
  List<Object?> get props => [watchlists, selectedId];
}
