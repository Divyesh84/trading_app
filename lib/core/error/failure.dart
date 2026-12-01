import 'package:equatable/equatable.dart';

/// Why an operation could not be completed.
///
/// Failures cross layer boundaries as *values*, the left side of an
/// `Either<Failure, T>`, instead of as thrown exceptions, so every caller
/// has to decide what to do with them. [message] is written for the user
/// and can be shown as-is.
abstract class Failure extends Equatable {
  const Failure();

  String get message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => message;
}
