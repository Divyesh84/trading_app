import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/market/domain/failures/market_failure.dart';
import 'package:trading_app/features/market/domain/usecases/set_tick_rate.dart';

import '../../../../support/mocks.dart';

void main() {
  final repository = MockMarketRepository();
  final setTickRate = SetTickRate(marketRepository: repository);

  test('sets the rate', () {
    when(() => repository.setTickRate(5)).thenReturn(const Right(unit));

    expect(setTickRate(const SetTickRateParam(5)), const Right<Failure, Unit>(unit));
    verify(() => repository.setTickRate(5)).called(1);
  });

  test('passes on the failure for a fixed-rate feed', () {
    when(() => repository.setTickRate(5)).thenReturn(const Left(FixedTickRateFailure()));

    expect(setTickRate(const SetTickRateParam(5)), const Left<Failure, Unit>(FixedTickRateFailure()));
  });
}
