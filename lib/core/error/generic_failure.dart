import 'package:trading_app/core/error/failure.dart';

/// An unexpected error with nothing more specific to tell the user.
class GenericFailure extends Failure {
  const GenericFailure([this.message = 'Something went wrong. Please try again.']);

  @override
  final String message;
}
