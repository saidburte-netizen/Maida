import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:maida_sacco/core/cache/cache_manager.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('maida-cache-test');
    Hive.init(directory.path);
  });

  tearDown(() async {
    for (final box in Hive.boxes.toList(growable: false)) {
      await box.deleteFromDisk();
    }
    await directory.delete(recursive: true);
  });

  test('scopes reads and writes per user', () async {
    final cache = CacheManager();
    await cache.openForUser('a');
    await cache.putMap('state', {'value': '1.00'});
    expect(cache.readMap('state'), {'value': '1.00'});

    await cache.openForUser('b');
    expect(cache.readMap('state'), isNull);
    await cache.putMap('state', {'value': '2.00'});
    expect(cache.readMap('state'), {'value': '2.00'});

    await cache.wipeAllForLogout();
    expect(
      Hive.boxes.where((box) => box.name.startsWith('maida_cache_')),
      isEmpty,
    );
  });

  test(
    'wipe clears and deletes all user cache boxes, leaving settings boxes',
    () async {
      final cache = CacheManager();
      await cache.openForUser('a');
      await cache.putMap('share', {'version': 1});
      await Hive.openBox<dynamic>('global_settings');

      await cache.wipeAllForLogout();

      expect(
        Hive.boxes.where((box) => box.name.startsWith('maida_cache_')),
        isEmpty,
      );
      expect(
        Hive.boxes.where((box) => box.name == 'global_settings'),
        hasLength(1),
      );
    },
  );

  test('does not create json values for missing keys', () {
    final cache = CacheManager();
    expect(cache.readMap('missing'), isNull);
    expect(cache.readTime('missing'), isNull);
  });
}
