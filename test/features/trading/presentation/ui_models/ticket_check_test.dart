import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/presentation/ui_models/ticket_check.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  test('allows submit only for a valued order with nothing wrong', () {
    expect(TicketCheck(orderValue: rs('100.00')).canSubmit, isTrue);
    expect(TicketCheck(orderValue: rs('100.00'), failure: const FeedUnavailable()).canSubmit, isFalse);
    expect(TicketCheck.none.canSubmit, isFalse);
  });

  test('is equal by value', () {
    expect(TicketCheck(orderValue: rs('1.00')), TicketCheck(orderValue: rs('1.00')));
    expect(TicketCheck(orderValue: rs('1.00')), isNot(TicketCheck.none));
  });
}
