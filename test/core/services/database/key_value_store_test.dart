import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trading_app/core/services/database/key_value_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesStore', () {
    test('writes, reads and removes strings', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPreferencesStore(await SharedPreferences.getInstance());

      expect(store.read('k'), isNull);
      await store.write('k', 'v');
      expect(store.read('k'), 'v');
      await store.remove('k');
      expect(store.read('k'), isNull);
    });

    test('treats a value of the wrong type as absent instead of crashing', () async {
      SharedPreferences.setMockInitialValues({'k': 42});
      final store = SharedPreferencesStore(await SharedPreferences.getInstance());

      expect(store.read('k'), isNull);
    });
  });

  test('InMemoryKeyValueStore removes keys and exposes a read-only snapshot', () async {
    final store = InMemoryKeyValueStore({'a': '1', 'b': '2'});
    await store.remove('a');

    expect(store.snapshot, {'b': '2'});
    expect(() => store.snapshot['c'] = '3', throwsUnsupportedError);
  });
}
