import 'dart:math' as math;

/// [items] with the item at [oldIndex] moved so that it ends up at
/// [newIndex] (`ReorderableListView.onReorderItem` semantics: the index
/// after the move, already adjusted for the item's removal).
///
/// [newIndex] is clamped to the list. Returns null when [oldIndex] is out of
/// range or nothing would move.
List<T>? moveItem<T>(List<T> items, int oldIndex, int newIndex) {
  if (oldIndex < 0 || oldIndex >= items.length) {
    return null;
  }
  final target = math.max(0, math.min(newIndex, items.length - 1));
  if (target == oldIndex) {
    return null;
  }
  final moved = [...items];
  final item = moved.removeAt(oldIndex);
  moved.insert(target, item);
  return moved;
}
