import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/presentation/widgets/trade_fab.dart';

import '../../support/app_harness.dart';

void main() {
  testWidgets('app starts on the watchlist with four destinations', (tester) async {
    await pumpTradingApp(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['Watchlist', 'Markets', 'Holdings', 'Orders']) {
      expect(
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Watchlist')), findsOneWidget);
    expect(find.text('021 INDEX'), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
  });

  testWidgets('order history is listed after a trade', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Orders');
    expect(find.text('No orders yet'), findsOneWidget);

    await app.portfolio.placeMarketOrder(
      symbol: 'ITC',
      side: OrderSide.buy,
      quantity: 3,
    );
    // The new order reaches the screen through the portfolio bloc's stream.
    await tester.pumpAndSettle();

    expect(find.text('No orders yet'), findsNothing);
    expect(find.text('ITC'), findsOneWidget);
    expect(find.text('BUY'), findsOneWidget);
  });

  testWidgets('the Trade button is on every tab', (tester) async {
    await pumpTradingApp(tester);
    for (final tab in ['Watchlist', 'Markets', 'Holdings', 'Orders']) {
      await goToTab(tester, tab);
      expect(find.byKey(tradeFabKey), findsOneWidget, reason: tab);
    }
  });
}
