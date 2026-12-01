import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/home/presentation/home_tab.dart';
import 'package:trading_app/features/home/presentation/pages/home_page.dart';

void main() {
  test('each tab lives at /home/<name>', () {
    expect([for (final tab in HomeTab.values) tab.route], [
      '/home/watchlist',
      '/home/market',
      '/home/holdings',
      '/home/orders',
    ]);
    expect(HomePage.route(HomeTab.orders), HomeTab.orders.route);
  });

  test('finds a tab by name', () {
    expect(HomeTab.fromName('holdings'), HomeTab.holdings);
    expect(HomeTab.fromName('nope'), isNull);
    expect(HomeTab.fromName(null), isNull);
  });
}
