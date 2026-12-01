import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/app/trading_app.dart';
import 'package:trading_app/core/storage/key_value_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = AppServices.create(storage: await _openStorage());
  runApp(TradingApp(services: services));
}

/// Opens the platform store. If that fails the app still starts, with
/// session-only storage, rather than showing a blank screen.
Future<KeyValueStore> _openStorage() async {
  try {
    return SharedPreferencesStore(await SharedPreferences.getInstance());
  } catch (error, stackTrace) {
    debugPrint('Persistent storage unavailable; changes will not be saved.\n$error\n$stackTrace');
    return InMemoryKeyValueStore();
  }
}
