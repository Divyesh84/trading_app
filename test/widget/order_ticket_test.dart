import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_screen.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../support/app_harness.dart';

Future<TestApp> openTicket(WidgetTester tester, String symbol) async {
  final app = await pumpTradingApp(tester);
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => OrderTicketScreen(symbol: symbol))));
  await tester.pumpAndSettle();
  return app;
}

Finder get quantityField => find.byKey(const Key('quantity-field'));

bool submitEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('submit-order'))).onPressed != null;

String orderValueText(WidgetTester tester) =>
    tester.widget<Text>(find.descendant(of: find.byKey(const Key('order-value')), matching: find.byType(Text)).last).data!;

void main() {
  testWidgets('blocks fractional, negative, zero and empty quantities', (tester) async {
    await openTicket(tester, 'INFY');
    expect(submitEnabled(tester), isTrue, reason: 'starts with a valid quantity of 1');

    final cases = {
      '1.5': 'Quantity must be a whole number of shares',
      '-3': 'Quantity cannot be negative',
      '0': 'Quantity must be at least 1',
      '': 'Enter a quantity',
    };
    for (final MapEntry(key: input, value: message) in cases.entries) {
      await tester.enterText(quantityField, input);
      await tester.pump();
      expect(find.text(message), findsOneWidget, reason: 'input "$input"');
      expect(submitEnabled(tester), isFalse, reason: 'input "$input"');
    }
  });

  testWidgets('LTP and order value update live while the ticket is open', (tester) async {
    final app = await openTicket(tester, 'INFY');
    await tester.enterText(quantityField, '10');
    await tester.pump();
    expect(orderValueText(tester), '₹15,238.50'); // 10 × 1,523.85

    app.feed.pushPrice('INFY', '1530.05');
    await tester.pump();

    expect(orderValueText(tester), '₹15,300.50');
    expect(textIn(tester, find.byKey(const ValueKey('ticket-ltp'))), '₹1,530.05');
  });

  testWidgets('blocks a buy whose value exceeds the balance', (tester) async {
    final app = await openTicket(tester, 'INFY');
    await tester.enterText(quantityField, '656'); // 656 × 1,523.85 = 9,99,645.60
    await tester.pump();
    expect(submitEnabled(tester), isTrue);

    // The price ticks up while the form is open and the same order no
    // longer fits in the wallet.
    app.feed.pushPrice('INFY', '1525.00'); // 656 × 1,525 = 10,00,400
    await tester.pump();

    expect(find.byKey(const Key('order-error')), findsOneWidget);
    expect(find.textContaining('Insufficient balance'), findsOneWidget);
    expect(submitEnabled(tester), isFalse);
  });

  testWidgets('a buy fills at the LTP, debits the wallet and creates a holding', (tester) async {
    final app = await openTicket(tester, 'INFY');
    app.feed.pushPrice('INFY', '1525.35');
    await tester.enterText(quantityField, '7');
    await tester.pump();

    await tester.tap(find.byKey(const Key('submit-order')));
    await tester.pumpAndSettle();

    expect(find.byType(OrderConfirmationScreen), findsOneWidget);
    expect(find.text('Bought 7 INFY'), findsOneWidget);

    final portfolio = app.services.portfolio.portfolio;
    expect(portfolio.cash, Portfolio.initialCash - Money.parse('10677.45'));
    expect(portfolio.holdings['INFY']!.quantity, 7);
    expect(portfolio.holdings['INFY']!.averageCost, Money.parse('1525.35'));
    expect(portfolio.orders.single.price, Money.parse('1525.35'));
  });

  testWidgets('a sell for more than is held is blocked', (tester) async {
    final app = await pumpTradingApp(tester);
    await app.services.portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 5);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(MaterialPageRoute<void>(
      builder: (_) => const OrderTicketScreen(symbol: 'ITC', initialSide: OrderSide.sell),
    )));
    await tester.pumpAndSettle();

    await tester.enterText(quantityField, '6');
    await tester.pump();
    expect(find.text('Cannot sell 6 ITC: you hold only 5.'), findsOneWidget);
    expect(submitEnabled(tester), isFalse);

    await tester.enterText(quantityField, '5');
    await tester.pump();
    expect(submitEnabled(tester), isTrue);
  });

  testWidgets('Trade button opens a blank ticket; choosing a stock enables the order',
      (tester) async {
    await pumpTradingApp(tester);
    await tester.tap(find.byKey(const Key('trade-fab')));
    await tester.pumpAndSettle();

    expect(find.text('New order'), findsOneWidget);
    expect(find.text('Select a stock'), findsOneWidget);
    expect(submitEnabled(tester), isFalse);

    await tester.tap(find.byKey(const Key('stock-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-INFY')));
    await tester.pumpAndSettle();

    expect(find.text('Buy INFY'), findsOneWidget);
    await tester.enterText(quantityField, '2');
    await tester.pump();
    expect(orderValueText(tester), '₹3,047.70'); // 2 × 1,523.85
    expect(submitEnabled(tester), isTrue);

    await tester.tap(find.byKey(const Key('submit-order')));
    await tester.pumpAndSettle();
    expect(find.text('Bought 2 INFY'), findsOneWidget);
  });

  testWidgets('a pre-filled stock can be changed in the form', (tester) async {
    await openTicket(tester, 'TCS');
    expect(find.text('Buy TCS'), findsOneWidget);

    await tester.tap(find.byKey(const Key('stock-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('select-ITC')));
    await tester.pumpAndSettle();

    expect(find.text('Buy ITC'), findsOneWidget);
    expect(orderValueText(tester), '₹406.15'); // quantity 1 kept, ITC price
  });

  testWidgets('orders are blocked while the feed is paused', (tester) async {
    final app = await openTicket(tester, 'TCS');
    app.feed.stop();
    // The paused status reaches the screen through the feed cubit's stream,
    // which delivers asynchronously; the second pump draws it.
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Live prices are paused'), findsOneWidget);
    expect(submitEnabled(tester), isFalse);
  });
}
