part of 'quotes_bloc.dart';

sealed class QuotesEvent {
  const QuotesEvent();
}

/// Starts following live prices. Added once, when the bloc is created.
final class WatchQuotesEvent extends QuotesEvent {
  const WatchQuotesEvent();
}
