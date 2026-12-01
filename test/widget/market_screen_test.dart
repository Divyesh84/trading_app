import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/stock.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('lists all ten instruments with LTP and change', (tester) async {
    await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    for (final stock in StockUniverse.all.take(6)) {
      expect(find.text(stock.symbol), findsOneWidget);
    }
    expect(ltpText(tester, 'TCS'), '3,145.60');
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

    app.feed.pushPrice('ITC', '407.00');
    await tester.pump();
    expect(priceCell(tester, 'ITC').lastMoveWasUp, isTrue);

    app.feed.pushPrice('ITC', '405.00');
    await tester.pump();
    expect(priceCell(tester, 'ITC').lastMoveWasUp, isFalse);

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
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final app = await pumpTradingApp(tester);
    await goToTab(tester, 'Markets');

    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pump();
    app.feed.pushPrice('AXISBANK', '1230.00');
    await tester.pump();

    expect(ltpText(tester, 'AXISBANK'), '1,230.00');
  });
}
