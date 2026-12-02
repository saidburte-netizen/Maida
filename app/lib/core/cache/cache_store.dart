import 'package:hive_ce/hive.dart';

class CacheStore {
  CacheStore(this._box);

  final Box<dynamic> _box;

  static Future<CacheStore> open(String userScope) async {
    final box = await Hive.openBox<dynamic>('cache_$userScope');
    return CacheStore(box);
  }

  Future<void> putJson(String key, Map<String, dynamic> value) async {
    await _box.put(key, value);
  }

  Map<String, dynamic>? getJson(String key) {
    final value = _box.get(key);
    if (value is Map) {
      return value.cast<String, dynamic>();
    }
    return null;
  }

  Future<void> clear() => _box.clear();

  static Future<void> wipeAllForLogout() async {
    // Boxes are opened per user scope. Caller should clear active user box
    // and delete known boxes on logout.
  }
}
