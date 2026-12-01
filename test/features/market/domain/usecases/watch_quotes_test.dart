import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/watch_quotes.dart';

import '../../../../support/mocks.dart';

void main() {
  test('forwards the repository stream', () {
    final repository = MockMarketRepository();
    when(repository.watchQuotes).thenAnswer((_) => Stream.value(MarketSnapshot.empty));

    expect(WatchQuotes(marketRepository: repository)(const NoParams()), emits(MarketSnapshot.empty));
  });
}
