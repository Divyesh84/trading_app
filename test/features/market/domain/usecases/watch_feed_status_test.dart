import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/watch_feed_status.dart';

import '../../../../support/mocks.dart';

void main() {
  test('forwards the repository stream', () {
    final repository = MockMarketRepository();
    const stopped = FeedStatus(isRunning: false, stockCount: 10);
    when(repository.watchFeedStatus).thenAnswer((_) => Stream.value(stopped));

    expect(WatchFeedStatus(marketRepository: repository)(const NoParams()), emits(stopped));
  });
}
