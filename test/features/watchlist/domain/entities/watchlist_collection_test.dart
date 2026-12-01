import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';

import '../../../../support/watchlist_fixtures.dart';

Watchlist named(String id, String name) => Watchlist(id: id, name: name, symbols: const []);

void main() {
  test('the starter collection has two lists with the first open', () {
    var next = 0;
    final collection = WatchlistCollection.starter(newId: () => 'id-${next++}');

    expect(collection.watchlists.map((w) => w.name), ['My Watchlist', 'Banks']);
    expect(collection.selected!.name, 'My Watchlist');
    expect(collection.watchlists.map((w) => w.id), ['id-0', 'id-1']);
  });

  test('an unknown selection falls back to the first list, or none', () {
    expect(WatchlistCollection(watchlists: [mine, banks], selectedId: 'gone').selectedId, mine.id);
    expect(WatchlistCollection.empty.selected, isNull);
  });

  group('validateName', () {
    test('rejects empty, too long and duplicate (case-insensitive) names', () {
      expect(starter.validateName('   '), const EmptyWatchlistName());
      expect(starter.validateName('x' * 25), const WatchlistNameTooLong(WatchlistCollection.maxNameLength));
      expect(starter.validateName(' banks '), const DuplicateWatchlistName('banks'));
    });

    test('accepts a list keeping its own name when renamed', () {
      expect(starter.validateName('Banks', excludingId: banks.id), isNull);
      expect(starter.validateName('Pharma'), isNull);
    });

    test('messages are written for the user', () {
      expect(const EmptyWatchlistName().message, 'Enter a name');
      expect(const WatchlistNameTooLong(24).message, 'Use at most 24 characters');
      expect(const DuplicateWatchlistName('Banks').message, 'You already have a watchlist called "Banks"');
      expect(const WatchlistLimitReached(10).message, 'You can have at most 10 watchlists');
      expect(const WatchlistNotFound('x').message, contains('no longer exists'));
    });
  });

  test('a new list is added at the end and opened', () {
    final added = starter.withAdded(named('WL-3', 'Tech'));

    expect(added.watchlists.map((w) => w.name), ['My Watchlist', 'Banks', 'Tech']);
    expect(added.selectedId, 'WL-3');
  });

  test('only so many lists can be created', () {
    var collection = WatchlistCollection.empty;
    for (var i = 0; i < WatchlistCollection.maxWatchlists; i++) {
      expect(collection.canCreate, isTrue);
      collection = collection.withAdded(named('id-$i', 'List $i'));
    }
    expect(collection.canCreate, isFalse);
  });

  group('without', () {
    test('opens the neighbour when the open list is deleted', () {
      final three = starter.withAdded(named('WL-3', 'Tech')).withSelected(banks.id);

      final afterDelete = three.without(banks.id);
      expect(afterDelete.selectedId, 'WL-3', reason: 'the next list takes its place');
      expect(afterDelete.without('WL-3').selectedId, mine.id, reason: 'or the previous one at the end');
    });

    test('keeps the selection when another list is deleted', () {
      expect(starter.without(banks.id).selectedId, mine.id);
    });

    test('leaves nothing selected when the last list goes', () {
      expect(starter.without(mine.id).without(banks.id).selected, isNull);
    });

    test('ignores an unknown id', () {
      expect(starter.without('nope'), same(starter));
    });
  });

  test('replaces a list by id', () {
    final replaced = starter.withReplaced(banks.renamed('Private Banks'));
    expect(replaced.watchlists[1].name, 'Private Banks');
    expect(replaced.selectedId, mine.id);
  });

  test('selecting an unknown list changes nothing', () {
    expect(starter.withSelected('nope'), same(starter));
    expect(starter.withSelected(banks.id).selected, banks);
  });

  test('moving a list keeps the open one open', () {
    final three = starter.withAdded(named('WL-3', 'Tech'));

    final moved = three.withListMoved(2, 0);
    expect(moved.watchlists.map((w) => w.name), ['Tech', 'My Watchlist', 'Banks']);
    expect(moved.selectedId, 'WL-3');
    expect(three.withListMoved(5, 0), same(three));
  });
}
