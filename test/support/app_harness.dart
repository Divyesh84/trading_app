import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/app/trading_app.dart';
import 'package:trading_app/core/injector/injector.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';

import 'manual_market_feed.dart';

/// The full app wired to a hand-driven feed and in-memory storage.
class TestApp {
  TestApp(this.services, this.feed, this.storage);

  final AppServices services;
  final ManualMarketFeed feed;
  final InMemoryKeyValueStore storage;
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
  final services = getIt<AppServices>();
  // A fresh key guarantees a fresh app state when a test "restarts".
  await tester.pumpWidget(TradingApp(key: UniqueKey(), services: services));
  await tester.pump();
  return TestApp(services, feed, store);
}

/// Clears the injector, now and again when the current test ends, so no
/// test sees another test's objects.
Future<void> resetDependencies() async {
  await getIt.reset(dispose: false);
  addTearDown(() => getIt.reset(dispose: false));
}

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
