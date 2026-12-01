import 'package:dartz/dartz.dart' show Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/get_feed_status.dart';

import '../../../../support/mocks.dart';

void main() {
  test("returns the feed's status", () {
    final repository = MockMarketRepository();
    const status = FeedStatus(isRunning: true, stockCount: 10, ticksPerSecondPerStock: 2);
    when(() => repository.feedStatus).thenReturn(status);

    expect(GetFeedStatus(marketRepository: repository)(const NoParams()), const Right<Failure, FeedStatus>(status));
  });
}
