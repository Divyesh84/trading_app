import 'package:dartz/dartz.dart' show Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/usecases/start_market_feed.dart';

import '../../../../support/mocks.dart';

void main() {
  test('starts the feed', () {
    final repository = MockMarketRepository();

    expect(StartMarketFeed(marketRepository: repository)(const NoParams()), const Right<Failure, Unit>(unit));
    verify(repository.startFeed).called(1);
  });
}
