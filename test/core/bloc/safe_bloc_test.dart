import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/bloc/safe_bloc.dart';
import 'package:trading_app/core/bloc/safe_cubit.dart';

class _CounterBloc extends SafeBloc<int, int> {
  _CounterBloc() : super(0) {
    on<int>((event, emit) => emit(state + event));
  }
}

class _CounterCubit extends SafeCubit<int> {
  _CounterCubit() : super(0);

  void increment() => emit(state + 1);
}

void main() {
  blocTest<_CounterBloc, int>(
    'handles events while open',
    build: _CounterBloc.new,
    act: (bloc) => bloc
      ..add(1)
      ..add(2),
    expect: () => [1, 3],
  );

  test('SafeBloc ignores events added after close', () async {
    final bloc = _CounterBloc();
    await bloc.close();

    expect(() => bloc.add(1), returnsNormally);
    expect(bloc.state, 0);
  });

  test('SafeCubit ignores states emitted after close', () async {
    final cubit = _CounterCubit()..increment();
    expect(cubit.state, 1);
    await cubit.close();

    expect(cubit.increment, returnsNormally);
    expect(cubit.state, 1);
  });
}
