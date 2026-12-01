import 'package:get_it/get_it.dart';

/// The app's service locator. Everything long-lived is registered here by
/// `configureDependencies` (see `injector.dart`) and looked up by type.
final GetIt getIt = GetIt.instance;
