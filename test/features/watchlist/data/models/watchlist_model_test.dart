import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/watchlist/data/models/watchlist_model.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';

import '../../../../support/watchlist_fixtures.dart';

void main() {
  test('a collection survives a JSON round trip', () {
    final json = jsonDecode(jsonEncode(WatchlistCollectionModel.fromEntity(starter).toJson()));

    final restored = WatchlistCollectionModel.fromJson(json).toEntity();
    expect(restored, starter);
  });

  test('is saved as one versioned document', () {
    final json = WatchlistCollectionModel.fromEntity(starter).toJson();

    expect(json['version'], WatchlistCollectionModel.schemaVersion);
    expect(json['selectedId'], mine.id);
    expect(json['watchlists'], hasLength(2));
  });

  test('drops unknown and repeated symbols from a saved list', () {
    final model = WatchlistModel.fromJson({
      'id': 'WL-1',
      'name': 'Mixed',
      'symbols': ['TCS', 'NOTASTOCK', 'TCS', 42, 'INFY'],
    });

    expect(model.toEntity().symbols, ['TCS', 'INFY']);
  });

  test('a missing or non-string selection falls back to the first list', () {
    final restored = WatchlistCollectionModel.fromJson({
      'watchlists': [WatchlistModel.fromEntity(banks).toJson()],
      'selectedId': 7,
    }).toEntity();

    expect(restored.selectedId, banks.id);
  });

  test('anything that is not a saved collection is a FormatException', () {
    expect(() => WatchlistCollectionModel.fromJson('nope'), throwsFormatException);
    expect(() => WatchlistCollectionModel.fromJson({'lists': <Object?>[]}), throwsFormatException);
    expect(
      () => WatchlistCollectionModel.fromJson({
        'watchlists': [
          {'id': 'WL-1', 'name': 7, 'symbols': <Object?>[]},
        ],
      }),
      throwsFormatException,
    );
    expect(WatchlistCollectionModel.fromJson({'watchlists': <Object?>[]}).toEntity(), WatchlistCollection.empty);
  });
}
