import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/app/trading_app.dart';
import 'package:trading_app/core/injector/injector.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/usecases/create_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/delete_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/update_watchlist_stocks.dart';

import 'manual_market_feed.dart';

/// The full app wired to a hand-driven feed and in-memory storage.
class TestApp {
  TestApp(this.feed, this.storage);

  final ManualMarketFeed feed;
  final InMemoryKeyValueStore storage;
  final TestWatchlists watchlists = const TestWatchlists();
  final TestPortfolio portfolio = const TestPortfolio();
}

/// Reads the portfolio and places orders the way the app does (through its
/// use cases), for tests that set up state without tapping through the UI.
///
/// A change made here reaches the screen through the portfolio bloc's
/// stream, one async step later: pump twice (or `pumpAndSettle`) before
/// checking a screen that is already showing.
class TestPortfolio {
  const TestPortfolio();

  Portfolio get current => getIt<PortfolioRepository>().portfolio;

  /// Places a market order and returns the fill. Throws if it is rejected.
  Future<Order> placeMarketOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    final result = await getIt<PlaceMarketOrder>()(
      PlaceMarketOrderParam(symbol: symbol, side: side, quantity: quantity),
    );
    return result.fold((failure) => throw StateError('Order rejected: $failure'), (order) => order);
  }
}

/// Reads and changes the watchlists the way the app does (through its use
/// cases), for tests that set up state without tapping through the UI.
///
/// A change made here reaches the screen through the watchlist bloc's
/// stream, one async step later: pump twice (or `pumpAndSettle`) before
/// checking the screen.
class TestWatchlists {
  const TestWatchlists();

  WatchlistCollection get _current => getIt<WatchlistRepository>().watchlists;

  List<Watchlist> get watchlists => _current.watchlists;

  Watchlist? get selected => _current.selected;

  bool get canCreate => _current.canCreate;

  Watchlist create(String name) => getIt<CreateWatchlist>()(CreateWatchlistParam(name))
      .getOrElse(() => throw StateError('Could not create a watchlist called "$name"'));

  void delete(String id) => getIt<DeleteWatchlist>()(DeleteWatchlistParam(id));

  void reorder(String id, int oldIndex, int newIndex) =>
      getIt<ReorderWatchlistStocks>()(ReorderWatchlistStocksParam(id, oldIndex, newIndex));

  void setSymbols(String id, Set<String> symbols) =>
      getIt<UpdateWatchlistStocks>()(UpdateWatchlistStocksParam(id, symbols));

  /// Completes once every queued save has reached storage.
  Future<void> flushPendingSaves() =>
      (getIt<WatchlistRepository>() as WatchlistRepositoryImpl).flushPendingSaves();
}

/// Pumps the whole app in a phone-sized window (430×932 logical pixels
/// unless [viewSize] says otherwise).
Future<TestApp> pumpTradingApp(
  WidgetTester tester, {
  InMemoryKeyValueStore? storage,
  Size viewSize = const Size(430, 932),
}) async {
  tester.view.physicalSize = viewSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = storage ?? InMemoryKeyValueStore();
  final feed = ManualMarketFeed();
  // A "restart" registers everything again. The previous app's objects are
  // dropped without disposing, as they would be when the process ends.
  await resetDependencies();
  configureDependencies(storage: store, feed: feed);
  // A fresh key guarantees a fresh app state (and router) when a test
  // "restarts".
  await tester.pumpWidget(TradingApp(key: UniqueKey()));
  await tester.pump();
  return TestApp(feed, store);
}

/// Clears the injector, now and again when the current test ends, so no
/// test sees another test's objects.
Future<void> resetDependencies() async {
  await getIt.reset(dispose: false);
  addTearDown(() => getIt.reset(dispose: false));
}

/// The app's router.
GoRouter routerOf(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig! as GoRouter;

/// The location the app was last sent to with `go`, such as
/// `/home/holdings`. Pages pushed on top (the ticket, the confirmation) don't
/// change it.
String currentLocation(WidgetTester tester) =>
    routerOf(tester).routerDelegate.currentConfiguration.uri.toString();

/// Opens the order ticket the way the app does, and waits for it.
Future<void> pushTicket(WidgetTester tester, {String? symbol, OrderSide side = OrderSide.buy}) async {
  unawaited(routerOf(tester).push<void>(OrderTicketPage.route(symbol: symbol, side: side)));
  await tester.pumpAndSettle();
}

/// The debug-sheet display settings, as the app currently has them.
AppSettingsState appSettings(WidgetTester tester) =>
    tester.element(find.byType(MaterialApp)).read<AppSettingsCubit>().state;

Future<void> goToTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// The text currently shown by the live price cell for [symbol].
String ltpText(WidgetTester tester, String symbol) => textIn(tester, find.byKey(ValueKey('ltp-$symbol')));

String textIn(WidgetTester tester, Finder finder) {
  final text = find.descendant(of: finder, matching: find.byType(Text));
  return tester.widget<Text>(text.first).data!;
}

FlashingPriceState priceCell(WidgetTester tester, String symbol) =>
    tester.state<FlashingPriceState>(find.byKey(ValueKey('ltp-$symbol')));

/// Parses an on-screen amount such as `+₹1,234.50` back into [Money].
Money parseShown(String text) => Money.parse(text.replaceAll('₹', ''));
