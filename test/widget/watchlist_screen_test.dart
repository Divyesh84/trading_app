import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('shows the starter watchlist with live prices updating in place', (tester) async {
    final app = await pumpTradingApp(tester);

    expect(find.text('RELIANCE'), findsOneWidget);
    expect(ltpText(tester, 'RELIANCE'), '1,485.40');

    app.feed.pushPrice('RELIANCE', '1500.00');
    await tester.pump();

    expect(ltpText(tester, 'RELIANCE'), '1,500.00');
    expect(textIn(tester, find.byKey(const ValueKey('change-RELIANCE'))), '+14.60 (+0.98%)');
  });

  testWidgets('after a reorder every row still shows its own stock\'s price', (tester) async {
    final app = await pumpTradingApp(tester);
    final watchlist = app.services.watchlists.selected!;

    // RELIANCE, TCS, INFY, HDFCBANK, ITC  →  TCS, INFY, RELIANCE, HDFCBANK, ITC
    app.services.watchlists.reorder(watchlist.id, 0, 2);
    await tester.pump();

    app.feed.pushPrice('RELIANCE', '1510.00');
    app.feed.pushPrice('TCS', '3200.00');
    app.feed.pushPrice('INFY', '1530.00');
    await tester.pump();

    expect(ltpText(tester, 'RELIANCE'), '1,510.00');
    expect(ltpText(tester, 'TCS'), '3,200.00');
    expect(ltpText(tester, 'INFY'), '1,530.00');

    double top(String symbol) => tester.getTopLeft(find.byKey(ValueKey('ltp-$symbol'))).dy;
    expect(top('TCS'), lessThan(top('INFY')));
    expect(top('INFY'), lessThan(top('RELIANCE')));
    expect(top('RELIANCE'), lessThan(top('HDFCBANK')));
  });

  testWidgets('a removed stock disappears and stays gone after restart', (tester) async {
    final storage = InMemoryKeyValueStore();
    final app = await pumpTradingApp(tester, storage: storage);
    final watchlist = app.services.watchlists.selected!;

    await tester.drag(find.text('INFY'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ltp-INFY')), findsNothing);
    expect(app.services.watchlists.selected!.contains('INFY'), isFalse);
    expect(find.text('INFY removed from ${watchlist.name}'), findsOneWidget);

    // The undo SnackBar times out instead of persisting.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('INFY removed from ${watchlist.name}'), findsNothing);

    await app.services.watchlists.flushPendingSaves();
    await pumpTradingApp(tester, storage: storage);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('INFY'), findsNothing);
  });

  testWidgets('two watchlists with the same stock show identical live prices', (tester) async {
    final app = await pumpTradingApp(tester);

    app.feed.pushPrice('HDFCBANK', '1001.35');
    await tester.pump();
    final inFirst = ltpText(tester, 'HDFCBANK');

    await tester.tap(find.textContaining('Banks'));
    await tester.pumpAndSettle();
    final inSecond = ltpText(tester, 'HDFCBANK');

    expect(inFirst, '1,001.35');
    expect(inSecond, inFirst);
  });

  testWidgets('an empty watchlist shows an empty state', (tester) async {
    final app = await pumpTradingApp(tester);
    app.services.watchlists.create('Empty one');
    await tester.pump();

    expect(find.byKey(const Key('empty-watchlist')), findsOneWidget);
    expect(find.text('Add stocks'), findsWidgets);
  });

  testWidgets('creates a watchlist from the manage sheet, validating the name', (tester) async {
    final app = await pumpTradingApp(tester);

    await tester.tap(find.byKey(const Key('manage-watchlists')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new-watchlist')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('watchlist-name-field')), 'banks');
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.textContaining('already have a watchlist'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('watchlist-name-field')), 'Pharma');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(app.services.watchlists.selected!.name, 'Pharma');
    expect(find.byKey(const Key('empty-watchlist')), findsOneWidget);
  });

  testWidgets('manage sheet renames, reorders and deletes watchlists', (tester) async {
    final app = await pumpTradingApp(tester);
    final controller = app.services.watchlists;
    final mine = controller.watchlists[0];
    final banks = controller.watchlists[1];

    await tester.tap(find.byKey(const Key('manage-watchlists')));
    await tester.pumpAndSettle();

    // Rename "Banks" (validated by the same dialog as create).
    await tester.tap(find.byKey(ValueKey('rename-${banks.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('watchlist-name-field')), 'Private Banks');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(controller.watchlists[1].name, 'Private Banks');
    expect(find.text('Private Banks'), findsWidgets);

    // Drag it above "My Watchlist" by its handle. Move in small steps like a
    // finger does: the list only picks a new slot when the dragged row's top
    // edge passes through the upper half of another row, so one large jump
    // can skip that zone entirely.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(ValueKey('drag-${banks.id}'))),
    );
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(0, -8));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.watchlists.map((w) => w.id), [banks.id, mine.id]);

    // Delete "My Watchlist" after confirming.
    await tester.tap(find.byKey(ValueKey('delete-${mine.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(controller.watchlists.map((w) => w.id), [banks.id]);
    expect(controller.selected!.id, banks.id);
  });

  testWidgets('tapping a row opens the ticket pre-filled with that stock', (tester) async {
    await pumpTradingApp(tester);

    await tester.tap(find.text('TCS'));
    await tester.pumpAndSettle();

    final ticket = tester.widget<OrderTicketScreen>(find.byType(OrderTicketScreen));
    expect(ticket.symbol, 'TCS');
    expect(find.text('Tata Consultancy Services'), findsOneWidget);
  });

  testWidgets('saved watchlists are restored after restart', (tester) async {
    final storage = InMemoryKeyValueStore();
    final app = await pumpTradingApp(tester, storage: storage);
    final list = app.services.watchlists.create('Infra');
    app.services.watchlists.setSymbols(list.id, {'LT', 'BHARTIARTL'});
    await app.services.watchlists.flushPendingSaves();

    final restarted = await pumpTradingApp(tester, storage: storage);

    expect(restarted.services.watchlists.selected!.name, 'Infra');
    expect(find.text('LT'), findsOneWidget);
    expect(find.text('BHARTIARTL'), findsOneWidget);
  });
}
