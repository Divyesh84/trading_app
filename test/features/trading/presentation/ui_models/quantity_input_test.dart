import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/presentation/ui_models/quantity_input.dart';

void main() {
  int? valueOf(String raw) => switch (QuantityInput.parse(raw)) {
        ValidQuantity(:final value) => value,
        InvalidQuantityInput() => null,
      };

  String? errorOf(String raw) => switch (QuantityInput.parse(raw)) {
        ValidQuantity() => null,
        InvalidQuantityInput(:final message) => message,
      };

  test('accepts whole positive quantities', () {
    expect(valueOf('1'), 1);
    expect(valueOf(' 25 '), 25);
    expect(valueOf('007'), 7);
    expect(valueOf('+3'), 3);
    expect(valueOf('100000'), 100000);
  });

  test('rejects fractional quantities', () {
    expect(errorOf('1.5'), contains('whole number'));
    expect(errorOf('2,5'), contains('whole number'));
    expect(errorOf('1.0'), contains('whole number'));
    expect(errorOf('.5'), contains('whole number'));
  });

  test('rejects negative quantities', () {
    expect(errorOf('-3'), contains('negative'));
    expect(errorOf('-0.5'), contains('negative'));
  });

  test('rejects zero', () {
    expect(errorOf('0'), contains('at least 1'));
    expect(errorOf('000'), contains('at least 1'));
  });

  test('rejects empty and non-numeric input', () {
    expect(errorOf(''), 'Enter a quantity');
    expect(errorOf('ten'), isNotNull);
    expect(errorOf('1e3'), isNotNull);
  });

  test('rejects quantities over the per-order limit without overflowing', () {
    expect(errorOf('100001'), contains('Maximum'));
    expect(errorOf('99999999999999999999999'), contains('Maximum'));
  });
}
