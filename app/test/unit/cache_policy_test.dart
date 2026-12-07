import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/cache/cache_policy.dart';

void main() {
  const policy = CachePolicy();
  final now = DateTime.utc(2026, 1, 1, 12, 0, 0);

  test('fresh within 60s', () {
    final state = policy.evaluate(
      fetchedAt: now.subtract(const Duration(seconds: 30)),
      now: now,
      cachedVersion: 2,
      lastSeenVersion: 2,
    );
    expect(state, CacheState.fresh);
  });

  test('stale after 60s within 24h', () {
    final state = policy.evaluate(
      fetchedAt: now.subtract(const Duration(minutes: 5)),
      now: now,
      cachedVersion: 2,
      lastSeenVersion: 2,
    );
    expect(state, CacheState.stale);
  });

  test('expired after 24h', () {
    final state = policy.evaluate(
      fetchedAt: now.subtract(const Duration(hours: 25)),
      now: now,
      cachedVersion: 2,
      lastSeenVersion: 2,
    );
    expect(state, CacheState.expired);
  });

  test('ignore version regression', () {
    final state = policy.evaluate(
      fetchedAt: now.subtract(const Duration(seconds: 10)),
      now: now,
      cachedVersion: 1,
      lastSeenVersion: 2,
    );
    expect(state, CacheState.ignore);
  });

  test('ignores a cache timestamp in the future', () {
    final state = policy.evaluate(
      fetchedAt: now.add(const Duration(seconds: 1)),
      now: now,
      cachedVersion: 1,
      lastSeenVersion: 1,
    );

    expect(state, CacheState.ignore);
  });
}
