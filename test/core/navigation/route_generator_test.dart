import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/home/presentation/home_tab.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/presentation/pages/order_confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';

import '../../support/app_harness.dart';

Finder get marketList => find
    .descendant(
      of: find.byKey(const PageStorageKey<String>('market-scroll')),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  testWidgets('opens on the watchlist, and each tab has its own location', (tester) async {
    await pumpTradingApp(tester);
    expect(currentLocation(tester), '/home/watchlist');

    await goToTab(tester, 'Holdings');
    expect(currentLocation(tester), '/home/holdings');
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Holdings')), findsOneWidget);
  });

  testWidgets('a location that matches no page opens the first tab', (tester) async {
    await pumpTradingApp(tester);
    await goToTab(tester, 'Orders');

    for (final location in ['/home/nope', '/nowhere', '/']) {
      routerOf(tester).go(location);
      await tester.pumpAndSettle();
      expect(currentLocation(tester), HomeTab.watchlist.route, reason: location);
    }
  });

  testWidgets('switching tabs keeps each list where it was scrolled', (tester) async {
    await pumpTradingApp(tester, viewSize: const Size(400, 600));
    await goToTab(tester, 'Markets');
    await tester.drag(marketList, const Offset(0, -300));
    await tester.pumpAndSettle();
    final scrolled = tester.state<ScrollableState>(marketList).position.pixels;
    expect(scrolled, greaterThan(0));

    await goToTab(tester, 'Watchlist');
    await goToTab(tester, 'Markets');

    expect(tester.state<ScrollableState>(marketList).position.pixels, scrolled);
  });

  testWidgets('a ticket link opens the ticket it describes', (tester) async {
    await pumpTradingApp(tester);

    routerOf(tester).go(OrderTicketPage.route(symbol: 'TCS', side: OrderSide.sell));
    await tester.pumpAndSettle();

    expect(currentLocation(tester), '/ticket?symbol=TCS&side=sell');
    final ticket = tester.widget<OrderTicketPage>(find.byType(OrderTicketPage));
    expect(ticket.symbol, 'TCS');
    expect(ticket.initialSide, OrderSide.sell);
    expect(find.text('Sell TCS'), findsOneWidget);
  });

  testWidgets('a ticket link with an unknown stock or side opens a blank buy ticket', (tester) async {
    await pumpTradingApp(tester);

    routerOf(tester).go('/ticket?symbol=NOPE&side=short');
    await tester.pumpAndSettle();

    final ticket = tester.widget<OrderTicketPage>(find.byType(OrderTicketPage));
    expect(ticket.symbol, isNull);
    expect(ticket.initialSide, OrderSide.buy);
    expect(find.text('New order'), findsOneWidget);
  });

  testWidgets('an order link opens its confirmation', (tester) async {
    final app = await pumpTradingApp(tester);
    final order = await app.portfolio.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);

    routerOf(tester).go(OrderConfirmationPage.route(order.id));
    await tester.pumpAndSettle();

    expect(find.text('Bought 1 TCS'), findsOneWidget);
  });

  testWidgets('a link to an order no longer in the history says so', (tester) async {
    await pumpTradingApp(tester);

    routerOf(tester).go(OrderConfirmationPage.route('ORD-GONE'));
    await tester.pumpAndSettle();
    expect(find.text('Order not found'), findsOneWidget);

    await tester.tap(find.text('View orders'));
    await tester.pumpAndSettle();
    expect(currentLocation(tester), HomeTab.orders.route);
  });

  test('pages build their own locations', () {
    expect(OrderTicketPage.route(), '/ticket');
    expect(OrderTicketPage.route(symbol: 'TCS'), '/ticket?symbol=TCS');
    expect(OrderTicketPage.route(symbol: 'TCS', side: OrderSide.sell), '/ticket?symbol=TCS&side=sell');
    expect(OrderConfirmationPage.route('ORD-1'), '/order/ORD-1');
  });
}
