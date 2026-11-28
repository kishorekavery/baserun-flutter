import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:run_to_claim/data/models/run_preferences.dart';

/// Holds the runner's preferences for the whole app. The API has no
/// preferences route, so they live on this device.
class PreferencesService extends ChangeNotifier {
  PreferencesService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static final PreferencesService instance = PreferencesService();
  static const String _key = 'run_preferences';

  final FlutterSecureStorage _storage;

  RunPreferences _value = const RunPreferences();
  RunPreferences get value => _value;
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final raw = await _storage.read(key: _key);
      if (raw != null) {
        _value =
            RunPreferences.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (_) {
      // Unreadable storage shouldn't block the app; keep the defaults.
    }
    _loaded = true;
  }

  /// Applies [next] immediately. Returns false if it couldn't be stored, in
  /// which case it still holds until the app closes.
  Future<bool> update(RunPreferences next) async {
    _value = next;
    notifyListeners();
    try {
      await _storage.write(key: _key, value: jsonEncode(next.toJson()));
      return true;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  void reset() {
    _value = const RunPreferences();
    _loaded = false;
  }
}
