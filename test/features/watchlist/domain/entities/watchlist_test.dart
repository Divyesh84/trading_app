import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

import '../../../../support/watchlist_fixtures.dart';

void main() {
  test('withStocks keeps listed stocks in place, appends new ones and drops unticked', () {
    final updated = mine.withStocks({'ITC', 'TCS', 'SBIN', 'RELIANCE'});

    expect(updated.symbols, ['RELIANCE', 'TCS', 'ITC', 'SBIN']);
    expect(updated.id, mine.id);
  });

  test('withStock appends, or inserts at a clamped index', () {
    expect(banks.withStock('TCS').symbols.last, 'TCS');
    expect(banks.withStock('TCS', index: 1).symbols, ['HDFCBANK', 'TCS', 'ICICIBANK', 'SBIN', 'AXISBANK']);
    expect(banks.withStock('TCS', index: 99).symbols.last, 'TCS');
    expect(banks.withStock('TCS', index: -5).symbols.first, 'TCS');
  });

  test('withStock ignores unknown and already-listed stocks', () {
    expect(mine.withStock('NOTASTOCK'), same(mine));
    expect(mine.withStock('TCS'), same(mine));
  });

  test('withoutStock removes, and ignores a stock that is not listed', () {
    expect(mine.withoutStock('INFY').symbols, ['RELIANCE', 'TCS', 'HDFCBANK', 'ITC']);
    expect(mine.withoutStock('SBIN'), same(mine));
  });

  test('remove then add at the same index restores the order (undo)', () {
    final restored = mine.withoutStock('INFY').withStock('INFY', index: 2);
    expect(restored, mine);
  });

  test('withStockMoved uses onReorderItem semantics', () {
    expect(mine.withStockMoved(0, 2).symbols, ['TCS', 'INFY', 'RELIANCE', 'HDFCBANK', 'ITC']);
    expect(mine.withStockMoved(2, 2), same(mine));
  });

  test('renamed keeps the id and stocks', () {
    final renamed = banks.renamed('Private Banks');
    expect(renamed.name, 'Private Banks');
    expect(renamed.id, banks.id);
    expect(renamed.symbols, banks.symbols);
  });

  test('symbols are unmodifiable and equality is by value', () {
    expect(() => mine.symbols.add('SBIN'), throwsUnsupportedError);
    expect(Watchlist(id: 'x', name: 'A', symbols: const ['TCS']), Watchlist(id: 'x', name: 'A', symbols: const ['TCS']));
    expect(Watchlist(id: 'x', name: 'A', symbols: const []).isEmpty, isTrue);
  });
}
