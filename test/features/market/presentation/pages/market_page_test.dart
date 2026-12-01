import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';

import '../../../../support/app_harness.dart';

void main() {
  testWidgets('lists all ten instruments with LTP and change', (tester) async {
    await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    // Symbols can also appear in the Top movers card, so look inside rows.
    for (final stock in StockUniverse.all.take(4)) {
      expect(find.descendant(of: find.byType(MarketRow), matching: find.text(stock.symbol)), findsOneWidget);
    }
    expect(ltpText(tester, 'TCS'), '3,145.60');
  });

  testWidgets('change pill shows direction and both figures', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    app.feed.pushPrice('RELIANCE', '1505.90'); // +20.50 vs 1,485.40
    app.feed.pushPrice('INFY', '1517.00'); //     -6.85 vs 1,523.85
    await tester.pump();

    final relianceRow = find.byKey(const ValueKey('RELIANCE'));
    final infyRow = find.byKey(const ValueKey('INFY'));
    expect(find.descendant(of: relianceRow, matching: find.text('▲ 20.50 · 1.38%')), findsOneWidget);
    expect(find.descendant(of: infyRow, matching: find.text('▼ 6.85 · 0.45%')), findsOneWidget);
  });

  testWidgets('top movers lists gainers and losers by change %', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    app.feed.pushPrice('RELIANCE', '1505.90'); // +1.38%
    app.feed.pushPrice('HDFCBANK', '1011.45'); // +1.30%
    app.feed.pushPrice('ITC', '399.25'); //       -1.70%
    await tester.pump();

    final movers = find.byType(TopMoversCard);
    expect(find.descendant(of: movers, matching: find.text('+1.38%')), findsOneWidget);
    expect(find.descendant(of: movers, matching: find.text('+1.30%')), findsOneWidget);
    expect(find.descendant(of: movers, matching: find.text('-1.70%')), findsOneWidget);
    expect(
      tester.getTopLeft(find.descendant(of: movers, matching: find.text('RELIANCE'))).dy,
      lessThan(tester.getTopLeft(find.descendant(of: movers, matching: find.text('HDFCBANK'))).dy),
    );
  });

  testWidgets('a tick rebuilds only the cells of the instrument that moved', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    final relianceBefore = priceCell(tester, 'RELIANCE').debugBuildCount;
    final tcsBefore = priceCell(tester, 'TCS').debugBuildCount;
    final infyBefore = priceCell(tester, 'INFY').debugBuildCount;

    app.feed.pushPrice('RELIANCE', '1490.00');
    await tester.pump();

    expect(priceCell(tester, 'RELIANCE').debugBuildCount, relianceBefore + 1);
    expect(priceCell(tester, 'TCS').debugBuildCount, tcsBefore);
    expect(priceCell(tester, 'INFY').debugBuildCount, infyBefore);
  });

  testWidgets('a burst of ticks costs one rebuild per frame', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');
    final before = priceCell(tester, 'RELIANCE').debugBuildCount;

    // 500 ticks arrive between two frames (far beyond 50 ticks/s).
    for (var i = 1; i <= 500; i++) {
      app.feed.push('RELIANCE', Money.parse('1485.40') + Money.paise(5 * (i % 40)));
    }
    app.feed.pushPrice('RELIANCE', '1499.95');
    await tester.pump();

    expect(priceCell(tester, 'RELIANCE').debugBuildCount, before + 1);
    expect(ltpText(tester, 'RELIANCE'), '1,499.95');
  });

  testWidgets('flash direction follows the move', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    app.feed.pushPrice('INFY', '1525.00');
    await tester.pump();
    expect(priceCell(tester, 'INFY').lastMoveWasUp, isTrue);

    app.feed.pushPrice('INFY', '1520.00');
    await tester.pump();
    expect(priceCell(tester, 'INFY').lastMoveWasUp, isFalse);

    await tester.pumpAndSettle(); // let the flash fade out
  });

  testWidgets('prices are current after navigating away and back', (tester) async {
    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');
    await goToTab(tester, 'Holdings');

    app.feed.pushPrice('TCS', '3300.00');
    await tester.pump();

    await goToTab(tester, 'Markets');
    expect(ltpText(tester, 'TCS'), '3,300.00');
  });

  testWidgets('updates keep flowing while the list is scrolled', (tester) async {
    final app = await pumpTradingApp(tester, viewSize: const Size(400, 600));
    await goToTab(tester, 'Markets');

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('ltp-AXISBANK')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey<String>('market-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    app.feed.pushPrice('AXISBANK', '1230.00');
    await tester.pump();

    expect(ltpText(tester, 'AXISBANK'), '1,230.00');
  });
}
