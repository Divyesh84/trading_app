import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/presentation/manage_watchlists_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_dialogs.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_screen.dart';

import '../support/app_harness.dart';

Finder pick(String symbol) => find.byKey(ValueKey('pick-$symbol'));

bool saveEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('picker-save'))).onPressed != null;

Future<void> togglePick(WidgetTester tester, String symbol) async {
  await tester.ensureVisible(pick(symbol));
  await tester.pump();
  await tester.tap(pick(symbol));
  await tester.pump();
}

void main() {
  testWidgets('search & add: tick, untick, search and save', (tester) async {
    final app = await pumpTradingApp(tester);
    final controller = app.services.watchlists;
    final id = controller.selected!.id;

    await tester.tap(find.byKey(const Key('search-add')));
    await tester.pumpAndSettle();
    expect(find.text('5/10 selected'), findsOneWidget);
    expect(saveEnabled(tester), isFalse, reason: 'nothing changed yet');

    await togglePick(tester, 'SBIN');
    await togglePick(tester, 'ITC');
    expect(find.text('5/10 selected'), findsOneWidget, reason: 'one in, one out');
    expect(saveEnabled(tester), isTrue);

    await tester.enterText(find.byKey(const Key('picker-search')), 'zzz');
    await tester.pump();
    expect(find.text('No stock matches "zzz"'), findsOneWidget);

    // Matches symbol or company name: "State Bank of India" and AXISBANK.
    await tester.enterText(find.byKey(const Key('picker-search')), 'bank');
    await tester.pump();
    expect(pick('SBIN'), findsOneWidget);
    expect(pick('AXISBANK'), findsOneWidget);
    expect(pick('TCS'), findsNothing);

    await tester.tap(find.byKey(const Key('picker-save')));
    await tester.pumpAndSettle();

    final saved = controller.watchlists.firstWhere((list) => list.id == id);
    expect(saved.symbols, ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'SBIN']);
    expect(find.byKey(const ValueKey('row-SBIN')), findsOneWidget);
    expect(find.byKey(const ValueKey('row-ITC')), findsNothing);
  });

  testWidgets('an empty watchlist is filled from its empty state', (tester) async {
    final app = await pumpTradingApp(tester);
    app.services.watchlists.create('Fresh');
    await tester.pump();

    await tester.tap(
      find.descendant(of: find.byKey(const Key('empty-watchlist')), matching: find.text('Add stocks')).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('0/10 selected'), findsOneWidget);

    await togglePick(tester, 'LT');
    await tester.tap(find.byKey(const Key('picker-save')));
    await tester.pumpAndSettle();

    expect(app.services.watchlists.selected!.symbols, ['LT']);
    expect(find.byKey(const ValueKey('row-LT')), findsOneWidget);
  });

  testWidgets('undo puts a removed stock back where it was', (tester) async {
    final app = await pumpTradingApp(tester);

    await tester.drag(find.text('INFY'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(app.services.watchlists.selected!.contains('INFY'), isFalse);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(app.services.watchlists.selected!.symbols, ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC']);
  });

  testWidgets('long-press and drag reorders the stocks', (tester) async {
    final app = await pumpTradingApp(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('row-RELIANCE'))),
    );
    await tester.pump(const Duration(milliseconds: 700)); // past the long-press delay
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, 8));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();

    final symbols = app.services.watchlists.selected!.symbols;
    expect(symbols.first, isNot('RELIANCE'));
    expect(symbols.toSet(), {'RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'});
  });

  testWidgets('with every watchlist deleted, a new one is created from the empty state', (tester) async {
    final app = await pumpTradingApp(tester);
    final controller = app.services.watchlists;
    for (final list in [...controller.watchlists]) {
      controller.delete(list.id);
    }
    await tester.pump();

    expect(find.text('No watchlists'), findsOneWidget);
    expect(find.byKey(const Key('search-add')), findsNothing);

    // The manage sheet says so too.
    await tester.tap(find.byKey(const Key('manage-watchlists')));
    await tester.pumpAndSettle();
    expect(find.text('No watchlists yet.'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20)); // tap the scrim to close it
    await tester.pumpAndSettle();
    expect(find.byType(ManageWatchlistsSheet), findsNothing);

    await tester.tap(find.text('Create watchlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('watchlist-name-field')), 'Tech');
    await tester.testTextInput.receiveAction(TextInputAction.done); // submit from the keyboard
    await tester.pumpAndSettle();

    expect(controller.selected!.name, 'Tech');
    expect(find.byKey(const Key('empty-watchlist')), findsOneWidget);
  });

  testWidgets('rename and delete can be cancelled; tapping a list opens it', (tester) async {
    final app = await pumpTradingApp(tester);
    final controller = app.services.watchlists;
    final banks = controller.watchlists[1];

    await tester.tap(find.byKey(const Key('manage-watchlists')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('rename-${banks.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('watchlist-name-field')), 'Whatever');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.watchlists[1].name, 'Banks');

    await tester.tap(find.byKey(ValueKey('delete-${banks.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Banks"?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.watchlists, hasLength(2));

    await tester.tap(
      find.descendant(of: find.byType(ManageWatchlistsSheet), matching: find.text('Banks')),
    );
    await tester.pumpAndSettle();
    expect(controller.selected!.id, banks.id);
    expect(find.byType(ManageWatchlistsSheet), findsNothing);
  });

  testWidgets('creating past the limit explains why instead of asking for a name', (tester) async {
    final app = await pumpTradingApp(tester);
    final controller = app.services.watchlists;
    for (var i = controller.watchlists.length; i < WatchlistController.maxWatchlists; i++) {
      controller.create('List $i');
    }
    await tester.pump();
    expect(controller.canCreate, isFalse);

    await createWatchlist(tester.element(find.byType(WatchlistScreen)), controller);
    await tester.pump();

    expect(find.text('You can have at most ${WatchlistController.maxWatchlists} watchlists'), findsOneWidget);
    expect(find.text('New watchlist'), findsNothing);
  });
}
