import 'package:trading_app/core/error/failure.dart';

/// Data could not be read from or written to device storage.
class StorageFailure extends Failure {
  const StorageFailure([this.message = 'Your changes could not be saved. Please try again.']);

  @override
  final String message;
}
