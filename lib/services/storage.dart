import 'package:shared_preferences/shared_preferences.dart';

import '../models/save_data.dart';

/// Persists SaveData as a single versioned JSON string in shared_preferences.
class StorageService {
  static const String _key = 'go_tire_save_v1';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<SaveData> load({DateTime? now}) async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_key);
    return SaveData.fromJsonString(raw, now: now);
  }

  Future<void> save(SaveData data) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs?.setString(_key, data.toJsonString());
  }

  Future<void> clear() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs?.remove(_key);
  }
}
