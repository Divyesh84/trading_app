import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_screen.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../support/app_harness.dart';

/// Storage whose portfolio writes can fail with an error that is *not* a
/// [StorageException], to reach the ticket's last-resort error path.
class _ExplodingStore extends InMemoryKeyValueStore {
  bool explode = false;

  @override
  Future<void> write(String key, String value) async {
    if (explode && key == PortfolioRepository.storageKey) throw StateError('disk on fire');
    await super.write(key, value);
  }
}

Future<void> pushTicket(WidgetTester tester, OrderTicketScreen ticket) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => ticket)));
  await tester.pumpAndSettle();
}

Finder get quantityField => find.byKey(const Key('quantity-field'));

String quantityText(WidgetTester tester) => tester.widget<TextField>(quantityField).controller!.text;

bool submitEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('submit-order'))).onPressed != null;

OrderTicketScreen openTicket(WidgetTester tester) =>
    tester.widget<OrderTicketScreen>(find.byType(OrderTicketScreen));

void main() {
  group('ticket', () {
    testWidgets('the ± buttons step the quantity and never go below 1', (tester) async {
      await pumpTradingApp(tester);
      await pushTicket(tester, const OrderTicketScreen(symbol: 'INFY'));
      expect(quantityText(tester), '1');

      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      expect(quantityText(tester), '3');

      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byTooltip('Decrease quantity'));
        await tester.pump();
      }
      expect(quantityText(tester), '1');

      await tester.enterText(quantityField, '');
      await tester.pump();
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      expect(quantityText(tester), '1', reason: 'an empty box steps up from zero');
    });

    testWidgets('switching to SELL checks holdings instead of cash', (tester) async {
      await pumpTradingApp(tester);
      await pushTicket(tester, const OrderTicketScreen(symbol: 'INFY'));
      expect(find.text('Buy INFY'), findsOneWidget);

      await tester.tap(
        find.descendant(of: find.byKey(const Key('side-selector')), matching: find.text('SELL')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sell INFY'), findsOneWidget);
      expect(find.text("You don't hold any INFY to sell."), findsOneWidget);
      expect(submitEnabled(tester), isFalse);
    });

    testWidgets('an order that cannot be saved is not placed and says so', (tester) async {
      final app = await pumpTradingApp(tester);
      await pushTicket(tester, const OrderTicketScreen(symbol: 'ITC'));
      app.storage.failWrites = true;

      await tester.tap(find.byKey(const Key('submit-order')));
      await tester.pumpAndSettle();

      expect(find.byType(OrderConfirmationScreen), findsNothing);
      expect(find.byKey(const Key('submit-error')), findsOneWidget);
      expect(find.textContaining('could not be saved'), findsOneWidget);
      expect(app.services.portfolio.portfolio.orders, isEmpty);

      // Editing the form clears the stale error.
      await tester.tap(find.byTooltip('Increase quantity'));
      await tester.pump();
      expect(find.byKey(const Key('submit-error')), findsNothing);
    });

    testWidgets('an unexpected failure shows a generic error', (tester) async {
      final storage = _ExplodingStore();
      final app = await pumpTradingApp(tester, storage: storage);
      await pushTicket(tester, const OrderTicketScreen(symbol: 'ITC'));
      storage.explode = true;

      await tester.tap(find.byKey(const Key('submit-order')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('submit-error')), findsOneWidget);
      expect(find.textContaining('Something went wrong'), findsOneWidget);
      expect(app.services.portfolio.portfolio.orders, isEmpty);
      expect(submitEnabled(tester), isTrue, reason: 'the user can try again');
    });

    testWidgets('the stock selector searches by symbol or name', (tester) async {
      await pumpTradingApp(tester);
      await tester.tap(find.byKey(const Key('trade-fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stock-field')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('selector-search')), 'zzz');
      await tester.pump();
      expect(find.text('No stock matches "zzz"'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('selector-search')), 'tata');
      await tester.pump();
      expect(find.byKey(const ValueKey('select-TCS')), findsOneWidget);
      expect(find.byKey(const ValueKey('select-INFY')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('select-TCS')));
      await tester.pumpAndSettle();
      expect(find.text('Buy TCS'), findsOneWidget);
    });
  });

  group('confirmation', () {
    testWidgets('a sell shows realised P&L; View holdings opens Holdings', (tester) async {
      final app = await pumpTradingApp(tester);
      await app.services.portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10); // @ 406.15
      app.feed.pushPrice('ITC', '410.15'); // +4.00 a share
      await pushTicket(tester, const OrderTicketScreen(symbol: 'ITC', initialSide: OrderSide.sell));

      await tester.enterText(quantityField, '10');
      await tester.pump();
      await tester.tap(find.byKey(const Key('submit-order')));
      await tester.pumpAndSettle();

      expect(find.text('Realised P&L'), findsOneWidget);
      expect(find.text('+₹40.00'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);

      await tester.tap(find.text('View holdings'));
      await tester.pumpAndSettle();
      expect(app.services.currentTab.value, HomeTab.holdings);
      expect(find.byType(OrderConfirmationScreen), findsNothing);
    });

    testWidgets('Done returns to where the ticket was opened', (tester) async {
      await pumpTradingApp(tester);
      await pushTicket(tester, const OrderTicketScreen(symbol: 'ITC'));
      await tester.tap(find.byKey(const Key('submit-order')));
      await tester.pumpAndSettle();
      expect(find.byType(OrderConfirmationScreen), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderConfirmationScreen), findsNothing);
      expect(find.byType(OrderTicketScreen), findsNothing);
    });
  });

  group('tabs', () {
    testWidgets('order history shows realised P&L and reopens the ticket', (tester) async {
      final app = await pumpTradingApp(tester);
      final portfolio = app.services.portfolio;
      await portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10); // @ 406.15
      app.feed.pushPrice('ITC', '410.15');
      await portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.sell, quantity: 4);
      await goToTab(tester, 'Orders');

      expect(find.text('Executed orders (2)'), findsOneWidget);
      expect(find.textContaining('Realised +₹16.00'), findsOneWidget);

      await tester.tap(find.text('SELL'));
      await tester.pumpAndSettle();
      expect(openTicket(tester).symbol, 'ITC');
      expect(openTicket(tester).initialSide, OrderSide.sell);
      expect(find.text('Sell ITC'), findsOneWidget);
    });

    testWidgets('empty order history links to the markets', (tester) async {
      final app = await pumpTradingApp(tester);
      await goToTab(tester, 'Orders');

      await tester.tap(find.text('Browse markets'));
      await tester.pumpAndSettle();
      expect(app.services.currentTab.value, HomeTab.market);
    });

    testWidgets('empty holdings link to the watchlist', (tester) async {
      final app = await pumpTradingApp(tester);
      await goToTab(tester, 'Holdings');

      await tester.tap(find.text('Go to watchlist'));
      await tester.pumpAndSettle();
      expect(app.services.currentTab.value, HomeTab.watchlist);
    });

    testWidgets('the holdings sort direction can be flipped', (tester) async {
      final app = await pumpTradingApp(tester);
      await app.services.portfolio.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);
      await app.services.portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 1);
      await goToTab(tester, 'Holdings');
      expect(find.byTooltip('Descending'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sort-direction')));
      await tester.pump();
      expect(find.byTooltip('Ascending'), findsOneWidget);
    });

    testWidgets('a market row and a top mover each open the ticket', (tester) async {
      final app = await pumpTradingApp(tester);
      await goToTab(tester, 'Markets');

      await tester.tap(find.descendant(of: find.byType(MarketRow), matching: find.text('TCS')));
      await tester.pumpAndSettle();
      expect(openTicket(tester).symbol, 'TCS');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();

      app.feed.pushPrice('RELIANCE', '1505.90');
      await tester.pump();
      await tester.tap(find.descendant(of: find.byType(TopMoversCard), matching: find.text('RELIANCE')));
      await tester.pumpAndSettle();
      expect(openTicket(tester).symbol, 'RELIANCE');
    });
  });
}
