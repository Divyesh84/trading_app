import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The persistence port the repositories depend on. Keeping it this small
/// means repositories are trivially testable with [InMemoryKeyValueStore]
/// and the storage plugin can be swapped without touching feature code.
abstract interface class KeyValueStore {
  /// Returns the stored value, or null if nothing is stored under [key].
  String? read(String key);

  /// Durably stores [value]. Throws a [StorageException] if it could not be
  /// written, so callers can refuse to report success for unsaved changes.
  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

class StorageException implements Exception {
  const StorageException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'StorageException: $message${cause == null ? '' : ' ($cause)'}';
}

/// [KeyValueStore] backed by `shared_preferences` (NSUserDefaults on iOS,
/// SharedPreferences on Android, localStorage on web).
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) {
    try {
      return _prefs.getString(key);
    } on Object catch (error) {
      // A value of the wrong type under our key: treat it as absent rather
      // than crashing on start-up.
      debugPrint('Ignoring unreadable value for "$key": $error');
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      final saved = await _prefs.setString(key, value);
      if (!saved) {
        throw StorageException('Could not save "$key"');
      }
    } on StorageException {
      rethrow;
    } on Object catch (error) {
      throw StorageException('Could not save "$key"', error);
    }
  }

  @override
  Future<void> remove(String key) async {
    try {
      await _prefs.remove(key);
    } on Object catch (error) {
      throw StorageException('Could not remove "$key"', error);
    }
  }
}

/// Session-only store, used by tests and as a fallback if the platform
/// store cannot be opened (the app still works; it just won't persist).
class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
      : _values = {...?initial};

  final Map<String, String> _values;

  /// When true, writes fail. Lets tests exercise persistence-failure paths.
  bool failWrites = false;

  Map<String, String> get snapshot => Map.unmodifiable(_values);

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) {
      throw StorageException('Simulated write failure for "$key"');
    }
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
  }
}
