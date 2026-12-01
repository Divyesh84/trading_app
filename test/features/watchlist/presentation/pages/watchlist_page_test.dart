import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';
import 'package:trading_app/features/watchlist/presentation/pages/watchlist_page.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/manage_watchlists_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_dialogs.dart';

import '../../../../support/app_harness.dart';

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

  testWidgets("after a reorder every row still shows its own stock's price", (tester) async {
    final app = await pumpTradingApp(tester);
    final watchlist = app.watchlists.selected!;

    // RELIANCE, TCS, INFY, HDFCBANK, ITC  →  TCS, INFY, RELIANCE, HDFCBANK, ITC
    app.watchlists.reorder(watchlist.id, 0, 2);
    await tester.pumpAndSettle();

    app.feed
      ..pushPrice('RELIANCE', '1510.00')
      ..pushPrice('TCS', '3200.00')
      ..pushPrice('INFY', '1530.00');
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
    final watchlist = app.watchlists.selected!;

    await tester.drag(find.text('INFY'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ltp-INFY')), findsNothing);
    expect(app.watchlists.selected!.contains('INFY'), isFalse);
    expect(find.text('INFY removed from ${watchlist.name}'), findsOneWidget);

    // The undo SnackBar times out instead of persisting.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('INFY removed from ${watchlist.name}'), findsNothing);

    await app.watchlists.flushPendingSaves();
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
    app.watchlists.create('Empty one');
    await tester.pumpAndSettle();

    expect(find.byKey(emptyWatchlistKey), findsOneWidget);
    expect(find.text('Add stocks'), findsWidgets);
  });

  testWidgets('creates a watchlist from the manage sheet, validating the name', (tester) async {
    final app = await pumpTradingApp(tester);

    await tester.tap(find.byKey(manageWatchlistsKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(newWatchlistKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(watchlistNameFieldKey), 'banks');
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.textContaining('already have a watchlist'), findsOneWidget);

    await tester.enterText(find.byKey(watchlistNameFieldKey), 'Pharma');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(app.watchlists.selected!.name, 'Pharma');
    expect(find.byKey(emptyWatchlistKey), findsOneWidget);
  });

  testWidgets('manage sheet renames, reorders and deletes watchlists', (tester) async {
    final app = await pumpTradingApp(tester);
    final controller = app.watchlists;
    final mine = controller.watchlists[0];
    final banks = controller.watchlists[1];

    await tester.tap(find.byKey(manageWatchlistsKey));
    await tester.pumpAndSettle();

    // Rename "Banks" (validated by the same dialog as create).
    await tester.tap(find.byKey(ValueKey('rename-${banks.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(watchlistNameFieldKey), 'Private Banks');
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

    final ticket = tester.widget<OrderTicketPage>(find.byType(OrderTicketPage));
    expect(ticket.symbol, 'TCS');
    expect(find.text('Tata Consultancy Services'), findsOneWidget);
  });

  testWidgets('saved watchlists are restored after restart', (tester) async {
    final storage = InMemoryKeyValueStore();
    final app = await pumpTradingApp(tester, storage: storage);
    final list = app.watchlists.create('Infra');
    app.watchlists.setSymbols(list.id, {'LT', 'BHARTIARTL'});
    await app.watchlists.flushPendingSaves();

    final restarted = await pumpTradingApp(tester, storage: storage);

    expect(restarted.watchlists.selected!.name, 'Infra');
    expect(find.text('LT'), findsOneWidget);
    expect(find.text('BHARTIARTL'), findsOneWidget);
  });
}
