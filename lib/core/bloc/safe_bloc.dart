import 'package:bloc/bloc.dart';

/// A [Bloc] that ignores events added after it has been closed, instead of
/// throwing. A late callback (a timer, a stream event, a tap during a page
/// transition) can then never crash a screen that has already gone away.
abstract class SafeBloc<Event, State> extends Bloc<Event, State> {
  SafeBloc(super.initialState);

  @override
  void add(Event event) {
    if (isClosed) {
      return;
    }
    super.add(event);
  }
}
