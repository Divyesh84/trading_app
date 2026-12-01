import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/theme/market_colors.dart';

void main() {
  test('MarketColors copyWith and lerp', () {
    const light = MarketColors.light;
    const dark = MarketColors.dark;
    const red = Color(0xFFFF0000);

    final copy = light.copyWith(gain: red);
    expect(copy.gain, red);
    expect(copy.loss, light.loss);
    expect(copy.neutral, light.neutral);
    expect(copy.buy, light.buy);
    expect(copy.sell, light.sell);
    expect(light.copyWith().gain, light.gain);

    final mid = light.lerp(dark, 0.5);
    expect(mid.gain, Color.lerp(light.gain, dark.gain, 0.5));
    expect(mid.sell, Color.lerp(light.sell, dark.sell, 0.5));
    expect(light.lerp(null, 0.5), same(light));
  });
}
