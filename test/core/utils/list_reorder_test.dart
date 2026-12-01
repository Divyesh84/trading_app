import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/utils/list_reorder.dart';

void main() {
  const items = ['a', 'b', 'c', 'd'];

  test('moves with onReorderItem semantics', () {
    expect(moveItem(items, 0, 2), ['b', 'c', 'a', 'd']); // a down to third
    expect(moveItem(items, 3, 0), ['d', 'a', 'b', 'c']); // d to the top
    expect(moveItem(items, 1, 3), ['a', 'c', 'd', 'b']); // b to the end
  });

  test('clamps the target and ignores moves that change nothing', () {
    expect(moveItem(items, 0, 99), ['b', 'c', 'd', 'a']);
    expect(moveItem(items, 2, 2), isNull);
    expect(moveItem(items, -1, 0), isNull);
    expect(moveItem(items, 4, 0), isNull);
  });

  test('leaves the original list untouched', () {
    final original = ['a', 'b'];
    moveItem(original, 0, 1);
    expect(original, ['a', 'b']);
  });
}
