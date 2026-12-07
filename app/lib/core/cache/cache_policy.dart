class CachePolicy {
  const CachePolicy({
    this.freshDuration = const Duration(seconds: 60),
    this.staleDuration = const Duration(hours: 24),
  });

  final Duration freshDuration;
  final Duration staleDuration;

  CacheState evaluate({
    required DateTime fetchedAt,
    required DateTime now,
    required int cachedVersion,
    required int? lastSeenVersion,
  }) {
    if (lastSeenVersion != null && cachedVersion < lastSeenVersion) {
      return CacheState.ignore;
    }
    final age = now.difference(fetchedAt);
    if (age.isNegative) return CacheState.ignore;
    if (age <= freshDuration) return CacheState.fresh;
    if (age <= staleDuration) return CacheState.stale;
    return CacheState.expired;
  }
}

enum CacheState { fresh, stale, expired, ignore }
