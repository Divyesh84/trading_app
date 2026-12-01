import 'package:equatable/equatable.dart';

import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';

/// What the quantity box on the order ticket says: a number of shares, or
/// why the text isn't one. (A view model: it only describes the input; the
/// order rules themselves live in the domain's `OrderValidator`.)
///
/// Parsing is deliberately strict and explains *why* input is invalid:
/// fractional, negative, zero, non-numeric and oversize quantities each
/// get their own message.
sealed class QuantityInput extends Equatable {
  const QuantityInput();

  static QuantityInput parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      return const InvalidQuantityInput('Enter a quantity');
    }

    if (_wholeNumber.hasMatch(text)) {
      final significant = text.replaceFirst(_leadingSignAndZeros, '');
      // More than 9 digits is over the limit; skip parsing to avoid overflow.
      if (significant.length > 9) {
        return _tooLarge;
      }
      final value = significant.isEmpty ? 0 : int.parse(significant);
      if (value == 0) {
        return const InvalidQuantityInput('Quantity must be at least 1');
      }
      if (value > OrderLimits.maxQuantity) {
        return _tooLarge;
      }
      return ValidQuantity(value);
    }
    if (_negativeNumber.hasMatch(text)) {
      return const InvalidQuantityInput('Quantity cannot be negative');
    }
    if (_decimalNumber.hasMatch(text)) {
      return const InvalidQuantityInput('Quantity must be a whole number of shares');
    }
    return const InvalidQuantityInput('Enter a whole number, e.g. 10');
  }

  static final RegExp _wholeNumber = RegExp(r'^\+?\d+$');
  static final RegExp _leadingSignAndZeros = RegExp(r'^\+?0*');
  static final RegExp _negativeNumber = RegExp(r'^-\s*\d*(?:[.,]\d*)?$');
  static final RegExp _decimalNumber = RegExp(r'^\+?\d*[.,]\d*$');

  static final InvalidQuantityInput _tooLarge = InvalidQuantityInput(
    'Maximum ${MoneyFormat.quantity(OrderLimits.maxQuantity)} shares per order',
  );
}

final class ValidQuantity extends QuantityInput {
  const ValidQuantity(this.value);

  final int value;

  @override
  List<Object> get props => [value];
}

final class InvalidQuantityInput extends QuantityInput {
  const InvalidQuantityInput(this.message);

  final String message;

  @override
  List<Object> get props => [message];
}
