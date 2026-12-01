import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Right, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/set_tick_rate.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';

import '../../../../support/mocks.dart';

const running = FeedStatus(isRunning: true, stockCount: 10, ticksPerSecondPerStock: 2);
const stopped = FeedStatus(isRunning: false, stockCount: 10, ticksPerSecondPerStock: 2);

void main() {
  late MockGetFeedStatus getFeedStatus;
  late MockWatchFeedStatus watchFeedStatus;
  late MockStartMarketFeed startMarketFeed;
  late MockStopMarketFeed stopMarketFeed;
  late MockSetTickRate setTickRate;
  late StreamController<FeedStatus> statuses;

  MarketFeedCubit build() => MarketFeedCubit(
        getFeedStatus: getFeedStatus,
        watchFeedStatus: watchFeedStatus,
        startMarketFeed: startMarketFeed,
        stopMarketFeed: stopMarketFeed,
        setTickRate: setTickRate,
      );

  setUp(() {
    getFeedStatus = MockGetFeedStatus();
    watchFeedStatus = MockWatchFeedStatus();
    startMarketFeed = MockStartMarketFeed();
    stopMarketFeed = MockStopMarketFeed();
    setTickRate = MockSetTickRate();
    // Like the real repository: starting or stopping reports the new status
    // synchronously.
    statuses = StreamController<FeedStatus>.broadcast(sync: true);
    when(() => getFeedStatus(const NoParams())).thenReturn(const Right(running));
    when(() => watchFeedStatus(const NoParams())).thenAnswer((_) => statuses.stream);
    when(() => startMarketFeed(const NoParams())).thenAnswer((_) {
      statuses.add(running);
      return const Right(unit);
    });
    when(() => stopMarketFeed(const NoParams())).thenAnswer((_) {
      statuses.add(stopped);
      return const Right(unit);
    });
    when(() => setTickRate(const SetTickRateParam(10))).thenReturn(const Right(unit));
  });

  tearDown(() => statuses.close());

  test("starts with the feed's current status", () {
    expect(build().state, running);
  });

  blocTest<MarketFeedCubit, FeedStatus>(
    'stop and start follow the reported status',
    build: build,
    act: (cubit) => cubit
      ..stop()
      ..start(),
    expect: () => [stopped, running],
  );

  test('pauses for the background and resumes on return', () {
    final cubit = build()..pauseForBackground();
    expect(cubit.state, stopped);

    cubit.resumeFromBackground();
    expect(cubit.state, running);
    verify(() => startMarketFeed(const NoParams())).called(1);
  });

  test('does not resume a feed the user paused', () {
    final cubit = build()
      ..stop()
      ..pauseForBackground() // already stopped: nothing to do
      ..resumeFromBackground();

    expect(cubit.state, stopped);
    verify(() => stopMarketFeed(const NoParams())).called(1);
    verifyNever(() => startMarketFeed(const NoParams()));
  });

  test('passes a new tick rate to the use case', () {
    build().setTickRate(10);

    verify(() => setTickRate(const SetTickRateParam(10))).called(1);
  });

  test('stops following the status once closed', () async {
    final cubit = build();
    await cubit.close();

    expect(() => statuses.add(stopped), returnsNormally);
    expect(cubit.state, running);
  });
}
