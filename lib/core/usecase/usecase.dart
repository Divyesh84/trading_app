// The contracts below are one-method interfaces on purpose: each use case is
// its own class, called like a function (see [UseCase]).
// ignore_for_file: one_member_abstracts

import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';

/// One application action, called like a function:
///
/// ```dart
/// final result = await placeMarketOrder(PlaceMarketOrderParam(...));
/// result.fold((failure) => ..., (order) => ...);
/// ```
///
/// Use cases are the only way the presentation layer reaches the domain.
/// They depend on repository *interfaces*, never on the data layer.
abstract interface class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

/// Like [UseCase], for actions answered immediately from memory (the
/// current prices, the feed's status) or that only change in-memory state.
/// Blocs can then read them in their constructor for their initial state.
abstract interface class SyncUseCase<T, Params> {
  Either<Failure, T> call(Params params);
}

/// A use case whose result is a stream of values, such as live prices.
abstract interface class StreamUseCase<T, Params> {
  Stream<T> call(Params params);
}

/// The params of a use case that takes none.
class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => const [];
}
