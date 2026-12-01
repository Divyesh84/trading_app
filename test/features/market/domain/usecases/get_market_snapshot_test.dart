import 'package:dartz/dartz.dart' show Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/get_market_snapshot.dart';

import '../../../../support/mocks.dart';

void main() {
  test('returns the snapshot on screen', () {
    final repository = MockMarketRepository();
    when(() => repository.snapshot).thenReturn(MarketSnapshot.empty);

    final result = GetMarketSnapshot(marketRepository: repository)(const NoParams());

    expect(result, const Right<Failure, MarketSnapshot>(MarketSnapshot.empty));
  });
}
