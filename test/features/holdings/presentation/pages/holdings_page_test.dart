import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/holdings/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';

import '../../../../support/app_harness.dart';

/// Buys TCS, ITC and SBIN at their previous close (the test feed opens
/// there) and opens the Holdings tab.
Future<TestApp> pumpWithHoldings(WidgetTester tester) async {
  final app = await pumpTradingApp(tester);
  final portfolio = app.portfolio;
  await portfolio.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10); // @ 3,145.60
  await portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 100); // @ 406.15
  await portfolio.placeMarketOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 20); // @ 965.20
  await goToTab(tester, 'Holdings');
  return app;
}

Money shownMoney(WidgetTester tester, Key key) => parseShown(tester.widget<Text>(find.byKey(key)).data!);

double rowTop(WidgetTester tester, String symbol) =>
    tester.getTopLeft(find.byKey(ValueKey('pnl-$symbol'))).dy;

void main() {
  testWidgets('shows an empty state when nothing is held', (tester) async {
    await pumpTradingApp(tester);
    await goToTab(tester, 'Holdings');
    expect(find.text('No holdings yet'), findsOneWidget);
  });

  testWidgets('rows show live P&L and the total equals the sum of rows', (tester) async {
    final app = await pumpWithHoldings(tester);

    app.feed.pushPrice('TCS', '3165.60'); // +200.00
    app.feed.pushPrice('ITC', '405.15'); //  -100.00
    await tester.pump();

    expect(shownMoney(tester, const ValueKey('pnl-TCS')), Money.parse('200.00'));
    expect(shownMoney(tester, const ValueKey('pnl-ITC')), Money.parse('-100.00'));
    expect(shownMoney(tester, const ValueKey('pnl-SBIN')), Money.zero);

    final rowSum = ['TCS', 'ITC', 'SBIN']
        .map((s) => shownMoney(tester, ValueKey('pnl-$s')))
        .fold(Money.zero, (a, b) => a + b);
    expect(shownMoney(tester, summaryPnlKey), rowSum);
    expect(shownMoney(tester, summaryPnlKey), Money.parse('100.00'));
    expect(shownMoney(tester, summaryInvestedKey), Money.parse('91375.00'));
    expect(shownMoney(tester, summaryCurrentKey), Money.parse('91475.00'));
  });

  testWidgets('defaults to P&L descending and re-sorts as a row turns from loss to gain',
      (tester) async {
    final app = await pumpWithHoldings(tester);
    app.feed.pushPrice('TCS', '3165.60'); // +200
    app.feed.pushPrice('ITC', '405.15'); //  -100
    await tester.pump();

    expect(rowTop(tester, 'TCS'), lessThan(rowTop(tester, 'SBIN')));
    expect(rowTop(tester, 'SBIN'), lessThan(rowTop(tester, 'ITC')));

    app.feed.pushPrice('ITC', '409.15'); // now +300
    await tester.pump();

    expect(rowTop(tester, 'ITC'), lessThan(rowTop(tester, 'TCS')));
    expect(rowTop(tester, 'TCS'), lessThan(rowTop(tester, 'SBIN')));
  });

  testWidgets('can sort by symbol', (tester) async {
    await pumpWithHoldings(tester);

    await tester.tap(find.byKey(sortFieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Symbol').last);
    await tester.pumpAndSettle();

    expect(rowTop(tester, 'ITC'), lessThan(rowTop(tester, 'SBIN')));
    expect(rowTop(tester, 'SBIN'), lessThan(rowTop(tester, 'TCS')));
  });

  testWidgets('selling the whole position removes the row', (tester) async {
    final app = await pumpWithHoldings(tester);
    expect(find.byKey(const ValueKey('pnl-SBIN')), findsOneWidget);

    await app.portfolio.placeMarketOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 20);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('pnl-SBIN')), findsNothing);
    expect(find.text('2 holdings'), findsOneWidget);
  });

  testWidgets('tapping a row opens the ticket for that stock', (tester) async {
    await pumpWithHoldings(tester);

    await tester.tap(find.text('ITC'));
    await tester.pumpAndSettle();

    expect(tester.widget<OrderTicketPage>(find.byType(OrderTicketPage)).symbol, 'ITC');
  });
}
