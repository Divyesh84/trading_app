import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Left, Right, unit;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/storage_failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/settings/presentation/bloc/reset_portfolio_cubit.dart';

import '../../../../support/mocks.dart';

void main() {
  late MockResetPortfolio resetPortfolio;

  setUp(() => resetPortfolio = MockResetPortfolio());

  ResetPortfolioCubit build() => ResetPortfolioCubit(resetPortfolio: resetPortfolio);

  test('starts idle', () {
    expect(build().state, const ResetPortfolioIdle());
  });

  blocTest<ResetPortfolioCubit, ResetPortfolioState>(
    'resets the account',
    setUp: () => when(() => resetPortfolio(const NoParams())).thenAnswer((_) async => const Right(unit)),
    build: build,
    act: (cubit) => cubit.reset(),
    expect: () => const [ResetPortfolioInProgress(), ResetPortfolioDone()],
    verify: (_) => verify(() => resetPortfolio(const NoParams())).called(1),
  );

  blocTest<ResetPortfolioCubit, ResetPortfolioState>(
    'reports a reset that could not be saved',
    setUp: () => when(() => resetPortfolio(const NoParams())).thenAnswer((_) async => const Left(StorageFailure())),
    build: build,
    act: (cubit) => cubit.reset(),
    expect: () => const [ResetPortfolioInProgress(), ResetPortfolioFailed(StorageFailure())],
  );

  blocTest<ResetPortfolioCubit, ResetPortfolioState>(
    'ignores a second reset while one is running',
    setUp: () => when(() => resetPortfolio(const NoParams())).thenAnswer((_) async => const Right(unit)),
    build: build,
    act: (cubit) => Future.wait([cubit.reset(), cubit.reset()]),
    expect: () => const [ResetPortfolioInProgress(), ResetPortfolioDone()],
    verify: (_) => verify(() => resetPortfolio(const NoParams())).called(1),
  );
}
