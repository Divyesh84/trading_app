import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/error/storage_failure.dart';

void main() {
  test('failures are equal when their type and message match', () {
    expect(const GenericFailure(), const GenericFailure());
    expect(const GenericFailure('a'), isNot(const GenericFailure('b')));
    expect(const GenericFailure('same'), isNot(const StorageFailure('same')));
  });

  test('a failure prints its user-facing message', () {
    expect(const StorageFailure().toString(), const StorageFailure().message);
    expect(const GenericFailure().message, contains('Something went wrong'));
  });
}
