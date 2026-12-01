import 'package:flutter/foundation.dart';

import 'package:trading_app/features/market/domain/entities/stock.dart';

/// A named, ordered list of instruments.
@immutable
class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required Iterable<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  /// Restores a watchlist, dropping symbols that are unknown or duplicated
  /// so a corrupt or outdated save can't break the screen.
  factory Watchlist.fromJson(Map<String, Object?> json) {
    final symbols = (json['symbols'] as List<Object?>)
        .whereType<String>()
        .where(StockUniverse.isKnown)
        .toSet(); // insertion-ordered: keeps the saved order
    return Watchlist(
      id: json['id'] as String,
      name: json['name'] as String,
      symbols: symbols,
    );
  }

  final String id;
  final String name;

  /// Symbols in display order. Unmodifiable; never contains duplicates.
  final List<String> symbols;

  bool get isEmpty => symbols.isEmpty;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist copyWith({String? name, Iterable<String>? symbols}) => Watchlist(
        id: id,
        name: name ?? this.name,
        symbols: symbols ?? this.symbols,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'symbols': symbols,
      };
}

/// Everything the watchlist feature persists.
@immutable
class WatchlistSnapshot {
  WatchlistSnapshot({required Iterable<Watchlist> watchlists, this.selectedId})
      : watchlists = List.unmodifiable(watchlists);

  final List<Watchlist> watchlists;
  final String? selectedId;
}
