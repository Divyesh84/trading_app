import 'package:trading_app/core/error/failure.dart';

/// Why a watchlist change couldn't be made.
sealed class WatchlistFailure extends Failure {
  const WatchlistFailure();
}

/// A name that can't be used for a watchlist.
sealed class WatchlistNameFailure extends WatchlistFailure {
  const WatchlistNameFailure();
}

final class EmptyWatchlistName extends WatchlistNameFailure {
  const EmptyWatchlistName();

  @override
  String get message => 'Enter a name';
}

final class WatchlistNameTooLong extends WatchlistNameFailure {
  const WatchlistNameTooLong(this.maxLength);

  final int maxLength;

  @override
  String get message => 'Use at most $maxLength characters';

  @override
  List<Object> get props => [maxLength];
}

final class DuplicateWatchlistName extends WatchlistNameFailure {
  const DuplicateWatchlistName(this.name);

  final String name;

  @override
  String get message => 'You already have a watchlist called "$name"';

  @override
  List<Object> get props => [name];
}

final class WatchlistLimitReached extends WatchlistFailure {
  const WatchlistLimitReached(this.limit);

  final int limit;

  @override
  String get message => 'You can have at most $limit watchlists';

  @override
  List<Object> get props => [limit];
}

/// The watchlist was deleted before the change reached it.
final class WatchlistNotFound extends WatchlistFailure {
  const WatchlistNotFound(this.id);

  final String id;

  @override
  String get message => 'That watchlist no longer exists.';

  @override
  List<Object> get props => [id];
}
