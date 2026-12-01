import 'package:bloc/bloc.dart';

/// A [Cubit] that ignores states emitted after it has been closed, instead
/// of throwing (for example when an awaited call finishes after the screen
/// that owned the cubit was popped).
abstract class SafeCubit<State> extends Cubit<State> {
  SafeCubit(super.initialState);

  @override
  void emit(State state) {
    if (isClosed) {
      return;
    }
    super.emit(state);
  }
}
