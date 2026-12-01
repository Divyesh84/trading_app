import 'dart:math';

/// Generates short, unique, roughly time-ordered identifiers such as
/// `ORD-M3K9X2A1-7`. Unique within a device, which is all a local app needs.
class IdGenerator {
  IdGenerator({Random? random, DateTime Function()? clock})
      : _random = random ?? Random(),
        _clock = clock ?? DateTime.now;

  final Random _random;
  final DateTime Function() _clock;
  int _counter = 0;

  String next(String prefix) {
    _counter++;
    final time = _clock().millisecondsSinceEpoch.toRadixString(36).toUpperCase();
    final salt = _random.nextInt(36 * 36).toRadixString(36).toUpperCase();
    return '$prefix-$time$salt-$_counter';
  }
}
