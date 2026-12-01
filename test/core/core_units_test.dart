import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/features/holdings/domain/holdings_sort.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/holding.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rejection.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

import '../support/manual_market_feed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesStore', () {
    test('writes, reads and removes strings', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPreferencesStore(await SharedPreferences.getInstance());

      expect(store.read('k'), isNull);
      await store.write('k', 'v');
      expect(store.read('k'), 'v');
      await store.remove('k');
      expect(store.read('k'), isNull);
    });

    test('treats a value of the wrong type as absent instead of crashing', () async {
      SharedPreferences.setMockInitialValues({'k': 42});
      final store = SharedPreferencesStore(await SharedPreferences.getInstance());

      expect(store.read('k'), isNull);
    });
  });

  test('InMemoryKeyValueStore removes keys and exposes a read-only snapshot', () async {
    final store = InMemoryKeyValueStore({'a': '1', 'b': '2'});
    await store.remove('a');

    expect(store.snapshot, {'b': '2'});
    expect(() => store.snapshot['c'] = '3', throwsUnsupportedError);
  });

  test('Money compares, hashes and prints', () {
    final a = Money.parse('10.50');
    final b = Money.parse('10.50');
    final c = Money.parse('11.00');

    expect(a <= b, isTrue);
    expect(a <= c, isTrue);
    expect(c <= a, isFalse);
    expect(c >= a, isTrue);
    expect(a >= b, isTrue);
    expect(a >= c, isFalse);
    expect(a.hashCode, b.hashCode);
    expect({a, b, c}, hasLength(2));
    expect(a.toString(), '₹10.50');
  });

  test('Percent sign, equality and printing', () {
    const up = Percent.basisPoints(138);
    const down = Percent.basisPoints(-45);

    expect(up.isPositive, isTrue);
    expect(up.isNegative, isFalse);
    expect(down.isNegative, isTrue);
    expect(Percent.zero.isPositive, isFalse);
    expect(up, const Percent.basisPoints(138));
    expect(up.hashCode, const Percent.basisPoints(138).hashCode);
    expect(up.toString(), '+1.38%');
    expect(down.toString(), '-0.45%');
  });

  test('MarketColors copyWith and lerp', () {
    const light = MarketColors.light;
    const dark = MarketColors.dark;
    const red = Color(0xFFFF0000);

    final copy = light.copyWith(gain: red);
    expect(copy.gain, red);
    expect(copy.loss, light.loss);
    expect(copy.neutral, light.neutral);
    expect(copy.buy, light.buy);
    expect(copy.sell, light.sell);
    expect(light.copyWith().gain, light.gain);

    final mid = light.lerp(dark, 0.5);
    expect(mid.gain, Color.lerp(light.gain, dark.gain, 0.5));
    expect(mid.sell, Color.lerp(light.sell, dark.sell, 0.5));
    expect(light.lerp(null, 0.5), same(light));
  });

  test('order rejections explain themselves', () {
    const rejections = <OrderRejection>[
      InsufficientHoldings(symbol: 'ITC', requested: 3, held: 0),
      UnknownInstrument('NOPE'),
      FeedUnavailable(),
      OrderNotSaved(),
    ];
    expect(rejections[0].message, "You don't hold any ITC to sell.");
    expect(rejections[1].message, 'NOPE is not a tradable instrument.');
    expect(rejections[2].message, contains('paused'));
    expect(rejections[3].message, contains('could not be saved'));
    for (final rejection in rejections) {
      expect(rejection.toString(), rejection.message);
    }
  });

  test('StockUniverse looks symbols up safely', () {
    expect(StockUniverse.tryBySymbol('TCS')!.name, 'Tata Consultancy Services');
    expect(StockUniverse.tryBySymbol('NOPE'), isNull);
    expect(() => StockUniverse.bySymbol('NOPE'), throwsArgumentError);
  });

  test('HoldingsSort equality', () {
    const a = HoldingsSort(HoldingsSortField.symbol, descending: false);
    const b = HoldingsSort(HoldingsSortField.symbol, descending: false);

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.reversed(), isNot(a));
    expect(HoldingsSort.byField(HoldingsSortField.pnl), HoldingsSort.initial);
  });

  test('saved holdings and orders with impossible values are rejected', () {
    expect(
      () => Holding.fromJson(<String, Object?>{'symbol': 'TCS', 'quantity': 0, 'investedPaise': 100}),
      throwsFormatException,
    );
    expect(
      () => Order.fromJson(<String, Object?>{'quantity': 5, 'pricePaise': 0}),
      throwsFormatException,
    );
  });

  test('an unreadable saved portfolio is set aside, not loaded', () async {
    final store = InMemoryKeyValueStore({PortfolioRepository.storageKey: '{not json'});

    expect(PortfolioRepository(store).load(), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(store.snapshot['${PortfolioRepository.storageKey}.corrupt'], '{not json');
  });

  group('QuoteStore', () {
    late ManualMarketFeed feed;
    late QuoteStore store;

    setUp(() {
      feed = ManualMarketFeed();
      store = QuoteStore(feed: feed, stocks: StockUniverse.all, scheduler: (flush) => flush());
    });

    tearDown(() async {
      store.dispose();
      await feed.dispose();
    });

    test('refuses unknown symbols', () {
      expect(() => store.listenable('NOPE'), throwsArgumentError);
      expect(() => store.latest('NOPE'), throwsArgumentError);
    });

    test('keeps the last good prices when the feed reports an error', () {
      feed.pushPrice('TCS', '3150.00');
      feed.pushError(StateError('connection lost'));
      feed.pushPrice('TCS', '3155.00');

      expect(store.displayed('TCS').ltp, Money.parse('3155.00'));
      expect(store.ticksReceived, 2);
    });
  });

  test('WatchlistController edge cases', () {
    final controller = WatchlistController(repository: WatchlistRepository(InMemoryKeyValueStore()))..load();
    final mine = controller.watchlists[0];
    final banks = controller.watchlists[1];

    expect(
      () => controller.rename(mine.id, 'banks'),
      throwsA(isA<WatchlistException>().having((e) => e.toString(), 'toString', contains('already'))),
    );

    // Deleting a list that isn't open keeps the current selection.
    controller.delete(banks.id);
    expect(controller.selected!.id, mine.id);

    controller.addSymbol(mine.id, 'SBIN');
    controller.addSymbol(mine.id, 'SBIN'); // already there: ignored
    controller.addSymbol(mine.id, 'NOPE'); // unknown: ignored
    expect(controller.selected!.symbols.last, 'SBIN');
    expect(controller.selected!.symbols.where((s) => s == 'SBIN'), hasLength(1));
  });

  test('default tick rate is 2 per stock without a --dart-define', () {
    expect(FeedDefaults.ticksPerSecondPerStock, 2);
  });

  test('AppServices uses the simulated feed by default and disposes cleanly', () async {
    final services = AppServices.create(storage: InMemoryKeyValueStore());

    expect(services.feed, isA<MockMarketFeed>());
    expect(services.quotes.isLive.value, isTrue);
    expect(services.currentTab.value, HomeTab.watchlist);

    await services.dispose();
  });

  test('AppScope notifies only when the services object changes', () async {
    final feedA = ManualMarketFeed();
    final feedB = ManualMarketFeed();
    final a = AppServices.create(storage: InMemoryKeyValueStore(), feed: feedA);
    final b = AppServices.create(storage: InMemoryKeyValueStore(), feed: feedB);
    addTearDown(a.dispose);
    addTearDown(b.dispose);

    final scope = AppScope(services: a, child: const SizedBox());
    expect(scope.updateShouldNotify(AppScope(services: a, child: const SizedBox())), isFalse);
    expect(scope.updateShouldNotify(AppScope(services: b, child: const SizedBox())), isTrue);
  });

  testWidgets('QuoteChange can show just the amount or just the percent', (tester) async {
    final stock = StockUniverse.bySymbol('RELIANCE'); // previous close 1,485.40
    final quote = ValueNotifier<Quote>(
      Quote.opening(stock, open: stock.previousClose, at: DateTime(2026, 12)).applyTick(
        PriceTick(symbol: 'RELIANCE', price: Money.parse('1505.90'), timestamp: DateTime(2026, 12)),
      ),
    );
    addTearDown(quote.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              QuoteChange(quote: quote, format: QuoteChangeFormat.amount),
              QuoteChange(quote: quote, format: QuoteChangeFormat.percent, colored: false),
            ],
          ),
        ),
      ),
    );

    expect(find.text('+20.50'), findsOneWidget);
    expect(find.text('+1.38%'), findsOneWidget);
    expect(MoneyFormat.percent(quote.value.changePercent), '+1.38%');
  });
}
