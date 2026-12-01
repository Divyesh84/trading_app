import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import 'package:trading_app/core/utils/list_reorder.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

/// A named, ordered list of stocks.
///
/// Immutable: every change returns a new [Watchlist]. Changes that wouldn't
/// do anything (an unknown or already-listed symbol, a move to the same
/// place) return this same object.
class Watchlist extends Equatable {
  Watchlist({
    required this.id,
    required this.name,
    required Iterable<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;

  /// Symbols in display order. Unmodifiable; never contains duplicates.
  final List<String> symbols;

  bool get isEmpty => symbols.isEmpty;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist renamed(String name) => Watchlist(id: id, name: name, symbols: symbols);

  /// Makes [selection] the contents: stocks already listed keep their
  /// position, new ones are appended in universe order, and stocks not in
  /// [selection] are removed.
  Watchlist withStocks(Set<String> selection) {
    final kept = symbols.where(selection.contains);
    final added = StockUniverse.symbols.where((symbol) => selection.contains(symbol) && !contains(symbol));
    return _withSymbols([...kept, ...added]);
  }

  /// Adds [symbol] at [index] (clamped to the list), or at the end when
  /// [index] is null. Used for "undo" after a removal.
  Watchlist withStock(String symbol, {int? index}) {
    if (!StockUniverse.isKnown(symbol) || contains(symbol)) {
      return this;
    }
    final position = index == null ? symbols.length : math.max(0, math.min(index, symbols.length));
    return _withSymbols([...symbols]..insert(position, symbol));
  }

  Watchlist withoutStock(String symbol) =>
      contains(symbol) ? _withSymbols(symbols.where((s) => s != symbol)) : this;

  /// Moves a stock with `ReorderableListView.onReorderItem` semantics.
  Watchlist withStockMoved(int oldIndex, int newIndex) {
    final moved = moveItem(symbols, oldIndex, newIndex);
    return moved == null ? this : _withSymbols(moved);
  }

  Watchlist _withSymbols(Iterable<String> next) => Watchlist(id: id, name: name, symbols: next);

  @override
  List<Object> get props => [id, name, symbols];
}
