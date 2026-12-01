import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/app/trading_app.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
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
  final services = AppServices.create(storage: store, feed: feed);
  // A fresh key guarantees a fresh app state when a test "restarts".
  await tester.pumpWidget(TradingApp(key: UniqueKey(), services: services));
  await tester.pump();
  return TestApp(services, feed, store);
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
