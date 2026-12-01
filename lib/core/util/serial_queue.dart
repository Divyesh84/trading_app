/// Runs asynchronous actions one at a time, in the order they were queued.
///
/// Used wherever a read-modify-write spans an `await` (placing an order and
/// persisting the new portfolio, saving watchlists) so two quick taps can
/// never interleave and act on stale state.
class SerialQueue {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    // Keep the chain alive even if this action fails; the caller still gets
    // the error through [result].
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
