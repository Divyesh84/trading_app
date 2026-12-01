part of 'watchlist_bloc.dart';

/// The watchlists on screen, and the last change that couldn't be made
/// (shown once as a snackbar).
///
/// The lists are always available (loaded from the device at start-up), so
/// there is no loading state.
final class WatchlistState extends Equatable {
  const WatchlistState({required this.watchlists, this.failure});

  final WatchlistCollection watchlists;
  final Failure? failure;

  @override
  List<Object?> get props => [watchlists, failure];
}
