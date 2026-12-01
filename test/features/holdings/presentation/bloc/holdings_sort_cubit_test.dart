import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_sort_cubit.dart';

void main() {
  test('starts with the biggest P&L first', () {
    expect(HoldingsSortCubit().state, HoldingsSort.initial);
  });

  blocTest<HoldingsSortCubit, HoldingsSort>(
    "sorting by a field uses that field's natural direction",
    build: HoldingsSortCubit.new,
    act: (cubit) => cubit
      ..sortBy(HoldingsSortField.symbol)
      ..sortBy(HoldingsSortField.currentValue),
    expect: () => const [
      HoldingsSort(HoldingsSortField.symbol, descending: false),
      HoldingsSort(HoldingsSortField.currentValue, descending: true),
    ],
  );

  blocTest<HoldingsSortCubit, HoldingsSort>(
    'reverse flips the direction',
    build: HoldingsSortCubit.new,
    act: (cubit) => cubit
      ..reverse()
      ..reverse(),
    expect: () => const [
      HoldingsSort(HoldingsSortField.pnl, descending: false),
      HoldingsSort(HoldingsSortField.pnl, descending: true),
    ],
  );
}
