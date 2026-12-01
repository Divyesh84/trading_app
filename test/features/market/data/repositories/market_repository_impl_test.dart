import 'dart:math';

import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/data/datasource/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/failures/market_failure.dart';

import '../../../../support/manual_market_feed.dart';

void main() {
  late ManualMarketFeed feed;
  late MarketRepositoryImpl repository;
  late List<void Function()> pendingFlushes;

  setUp(() {
    feed = ManualMarketFeed();
    pendingFlushes = [];
    repository = MarketRepositoryImpl(dataSource: feed, scheduler: pendingFlushes.add);
  });

  tearDown(() async {
    await repository.dispose();
    await feed.dispose();
  });

  void flush() {
    final callbacks = List.of(pendingFlushes);
    pendingFlushes.clear();
    for (final callback in callbacks) {
      callback();
    }
  }

  group('prices', () {
    test('starts every instrument at its opening price', () {
      for (final stock in StockUniverse.all) {
        expect(repository.snapshot.ltpOf(stock.symbol), stock.previousClose);
        expect(repository.snapshot.quoteOf(stock.symbol).change, Money.zero);
      }
      expect(repository.snapshot.revision, 0);
    });

    test('applies ticks to the latest quote at once but to the screen once per flush', () {
      final published = <MarketSnapshot>[];
      repository.watchQuotes().listen(published.add);

      for (var i = 1; i <= 100; i++) {
        feed.push('RELIANCE', Money.parse('1485.40') + Money.paise(5 * i));
      }

      // Orders see the newest price straight away...
      expect(repository.latestQuote('RELIANCE').getOrElse(() => fail('missing')).ltp, Money.parse('1490.40'));
      // ...while the screen hasn't been touched yet, and only one flush is queued.
      expect(repository.snapshot.ltpOf('RELIANCE'), Money.parse('1485.40'));
      expect(pendingFlushes, hasLength(1));

      flush();

      expect(published, hasLength(1), reason: '100 ticks are conflated into one update');
      final quote = published.single.quoteOf('RELIANCE');
      expect(quote.ltp, Money.parse('1490.40'));
      expect(quote.tickCount, 100);
      expect(quote.high, Money.parse('1490.40'));
      expect(published.single.revision, 1);
      expect(published.single.ticksReceived, 100);
    });

    test('keeps the same quote object for stocks that did not tick', () {
      final tcsBefore = repository.snapshot.quoteOf('TCS');

      feed.push('RELIANCE', Money.parse('1490.00'));
      flush();

      expect(repository.snapshot.quoteOf('TCS'), same(tcsBefore));
      expect(repository.snapshot.ltpOf('RELIANCE'), Money.parse('1490.00'));
    });

    test('ignores ticks for unknown instruments', () {
      feed.push('UNKNOWN', const Money.rupees(10));

      expect(pendingFlushes, isEmpty);
      expect(repository.snapshot.ticksReceived, 0);
    });

    test('computes change against the previous close', () {
      feed.push('ITC', Money.parse('410.15')); // previous close 406.15
      flush();

      final quote = repository.snapshot.quoteOf('ITC');
      expect(quote.change, Money.parse('4.00'));
      expect(quote.changePercent.basisPoints, 98); // 4.00 / 406.15 = 0.98%
    });

    test('latestQuote fails for a symbol the market does not list', () {
      expect(repository.latestQuote('NOPE'), const Left<Failure, Quote>(UnknownStockFailure('NOPE')));
    });

    test('keeps the last good prices when the feed reports an error', () {
      feed
        ..pushPrice('TCS', '3150.00')
        ..pushError(StateError('connection lost'))
        ..pushPrice('TCS', '3155.00');
      flush();

      expect(repository.snapshot.ltpOf('TCS'), Money.parse('3155.00'));
      expect(repository.snapshot.ticksReceived, 2);
    });
  });

  group('feed status', () {
    test('reports starts and stops', () {
      final statuses = <FeedStatus>[];
      repository.watchFeedStatus().listen(statuses.add);

      repository
        ..stopFeed()
        ..startFeed();

      expect(statuses.map((s) => s.isRunning), [false, true]);
      expect(repository.feedStatus.isRunning, isTrue);
      expect(repository.feedStatus.stockCount, StockUniverse.all.length);
    });

    test("refuses to change a fixed feed's tick rate", () {
      expect(repository.feedStatus.isRateAdjustable, isFalse);
      expect(repository.setTickRate(5), const Left<Failure, Unit>(FixedTickRateFailure()));
    });

    test('changes and reports the simulated tick rate', () async {
      final simulated = MockMarketFeedDataSource(stocks: StockUniverse.all, random: Random(5));
      final simulatedRepository = MarketRepositoryImpl(dataSource: simulated, scheduler: (_) {});
      final statuses = <FeedStatus>[];
      simulatedRepository.watchFeedStatus().listen(statuses.add);

      expect(simulatedRepository.setTickRate(10), const Right<Failure, Unit>(unit));

      expect(simulatedRepository.feedStatus.ticksPerSecondPerStock, 10);
      expect(simulatedRepository.feedStatus.ticksPerSecond, 100);
      expect(statuses.single.ticksPerSecondPerStock, 10);

      await simulatedRepository.dispose();
      await simulated.dispose();
    });
  });
}
