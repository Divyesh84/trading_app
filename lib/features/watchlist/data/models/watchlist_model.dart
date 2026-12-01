import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

/// How a [Watchlist] is stored: `{"id": ..., "name": ..., "symbols": [...]}`.
class WatchlistModel {
  const WatchlistModel({required this.id, required this.name, required this.symbols});

  factory WatchlistModel.fromEntity(Watchlist watchlist) =>
      WatchlistModel(id: watchlist.id, name: watchlist.name, symbols: watchlist.symbols);

  /// Throws a [FormatException] for anything that isn't a watchlist.
  /// Symbols that are unknown or repeated are dropped, so an outdated or
  /// hand-edited save can't break the screen.
  factory WatchlistModel.fromJson(Object? json) {
    if (json case {'id': final String id, 'name': final String name, 'symbols': final List<Object?> symbols}) {
      return WatchlistModel(
        id: id,
        name: name,
        // A set keeps insertion order: the saved order, without duplicates.
        symbols: symbols.whereType<String>().where(StockUniverse.isKnown).toSet().toList(),
      );
    }
    throw FormatException('Not a watchlist', json);
  }

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist toEntity() => Watchlist(id: id, name: name, symbols: symbols);

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'symbols': symbols};
}

/// How the whole [WatchlistCollection] is stored: one versioned document,
/// so a save is all-or-nothing.
class WatchlistCollectionModel {
  const WatchlistCollectionModel({required this.watchlists, this.selectedId});

  factory WatchlistCollectionModel.fromEntity(WatchlistCollection collection) => WatchlistCollectionModel(
        watchlists: [for (final list in collection.watchlists) WatchlistModel.fromEntity(list)],
        selectedId: collection.selectedId,
      );

  /// Throws a [FormatException] if [json] isn't a saved collection.
  factory WatchlistCollectionModel.fromJson(Object? json) {
    if (json case {'watchlists': final List<Object?> lists} && final Map<Object?, Object?> map) {
      final selectedId = map['selectedId'];
      return WatchlistCollectionModel(
        watchlists: [for (final list in lists) WatchlistModel.fromJson(list)],
        selectedId: selectedId is String ? selectedId : null,
      );
    }
    throw FormatException('Not a saved watchlist collection', json);
  }

  static const int schemaVersion = 1;

  final List<WatchlistModel> watchlists;
  final String? selectedId;

  WatchlistCollection toEntity() => WatchlistCollection(
        watchlists: [for (final list in watchlists) list.toEntity()],
        selectedId: selectedId,
      );

  Map<String, Object?> toJson() => {
        'version': schemaVersion,
        'selectedId': selectedId,
        'watchlists': [for (final list in watchlists) list.toJson()],
      };
}
