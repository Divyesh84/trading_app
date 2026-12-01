import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';

class _Double implements UseCase<int, int> {
  @override
  Future<Either<Failure, int>> call(int params) async => Right(params * 2);
}

void main() {
  test('a use case is called like a function', () async {
    final result = await _Double()(21);

    expect(result, const Right<Failure, int>(42));
  });

  test('NoParams values are all equal', () {
    expect(const NoParams(), const NoParams());
    expect(const NoParams().props, isEmpty);
  });
}
