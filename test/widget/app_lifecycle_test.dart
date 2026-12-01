import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

/// Delivers a lifecycle change the way the engine does, so the binding
/// walks through the intermediate states (resumed → inactive → hidden →
/// paused) before observers see the final one.
Future<void> moveTo(WidgetTester tester, AppLifecycleState state) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/lifecycle',
    const StringCodec().encodeMessage(state.toString()),
    (_) {},
  );
}

void main() {
  testWidgets('the feed pauses in the background and resumes on return', (tester) async {
    final app = await pumpTradingApp(tester);
    expect(app.feed.isRunning.value, isTrue);

    await moveTo(tester, AppLifecycleState.paused);
    expect(app.feed.isRunning.value, isFalse);

    await moveTo(tester, AppLifecycleState.resumed);
    expect(app.feed.isRunning.value, isTrue);
  });

  testWidgets('a feed the user paused stays paused after a trip to the background', (tester) async {
    final app = await pumpTradingApp(tester);
    app.feed.stop();

    await moveTo(tester, AppLifecycleState.paused);
    await moveTo(tester, AppLifecycleState.resumed);

    expect(app.feed.isRunning.value, isFalse);
  });
}
