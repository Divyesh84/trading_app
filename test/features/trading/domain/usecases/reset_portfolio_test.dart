import 'package:dartz/dartz.dart' show Left, Right, Unit, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/error/storage_failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/reset_portfolio.dart';

import '../../../../support/mocks.dart';

void main() {
  setUpAll(() => registerFallbackValue(Portfolio.initial()));

  late MockPortfolioRepository repository;
  late ResetPortfolio useCase;

  setUp(() {
    repository = MockPortfolioRepository();
    useCase = ResetPortfolio(portfolioRepository: repository);
  });

  test('saves the starting wallet with no holdings or orders', () async {
    when(() => repository.save(any())).thenAnswer((_) async => const Right(unit));

    expect(await useCase(const NoParams()), const Right<Failure, Unit>(unit));
    verify(() => repository.save(Portfolio.initial())).called(1);
  });

  test('reports a reset that could not be saved', () async {
    when(() => repository.save(any())).thenAnswer((_) async => const Left(StorageFailure()));

    expect(await useCase(const NoParams()), const Left<Failure, Unit>(StorageFailure()));
  });
}
