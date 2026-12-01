import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/market/domain/entities/stock.dart';

void main() {
  test('StockUniverse looks symbols up safely', () {
    expect(StockUniverse.tryBySymbol('TCS')!.name, 'Tata Consultancy Services');
    expect(StockUniverse.tryBySymbol('NOPE'), isNull);
    expect(() => StockUniverse.bySymbol('NOPE'), throwsArgumentError);
  });
}
