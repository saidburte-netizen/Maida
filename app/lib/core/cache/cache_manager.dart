import 'dart:convert';

import 'package:hive_ce/hive.dart';

/// Hive cache scoped to the signed-in member. Settings that must survive
/// logout (language, onboarding flags) live in separate global boxes.
class CacheManager {
  CacheManager({String prefix = 'maida_cache_'}) : _prefix = prefix;

  static const _registryBoxName = 'maida_cache_registry';

  final String _prefix;
  Box<dynamic>? _box;
  String? _userId;

  String get prefix => _prefix;
  String? get userId => _userId;

  Future<void> openForUser(String userId) async {
    if (_userId == userId && _box != null && _box!.isOpen) return;
    await _closeCurrent();
    _userId = userId;
    final boxName = '$_prefix$userId';
    _box = await Hive.openBox<dynamic>(boxName);
    final registry = await Hive.openBox<dynamic>(_registryBoxName);
    final raw = registry.get('names', defaultValue: <String>[]);
    final names = (raw as List).cast<String>();
    if (!names.contains(boxName)) {
      await registry.put('names', [...names, boxName]);
    }
  }

  Future<void> _closeCurrent() async {
    final box = _box;
    _box = null;
    _userId = null;
    if (box != null && box.isOpen) {
      await box.close();
    }
  }

  Future<void> putMap(String key, Map<String, dynamic> value) async {
    await _box?.put(key, jsonEncode(value));
  }

  Future<void> putTime(String key, DateTime value) async {
    await _box?.put(key, value.toUtc().toIso8601String());
  }

  Map<String, dynamic>? readMap(String key) {
    final raw = _box?.get(key);
    if (raw is! String) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return null;
  }

  DateTime? readTime(String key) {
    final raw = _box?.get(key);
    if (raw is! String) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> remove(String key) async {
    await _box?.delete(key);
  }

  Future<void> clearCurrent() async {
    await _box?.clear();
  }

  /// Clears and deletes every user cache box on this device. Call on logout.
  Future<void> wipeAllForLogout() async {
    await _closeCurrent();
    final registry = await Hive.openBox<dynamic>(_registryBoxName);
    final raw = registry.get('names', defaultValue: <String>[]);
    final names = (raw as List).cast<String>();
    for (final name in names) {
      if (Hive.isBoxOpen(name)) {
        final box = Hive.box<dynamic>(name);
        await box.clear();
        await box.deleteFromDisk();
      } else {
        final box = await Hive.openBox<dynamic>(name);
        await box.clear();
        await box.deleteFromDisk();
      }
    }
    await registry.clear();
    await registry.deleteFromDisk();
  }
}
