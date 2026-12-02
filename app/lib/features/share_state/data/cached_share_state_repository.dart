import '../../share_state/domain/share_state.dart';
import '../../share_state/domain/share_state_repository.dart';
import '../../../core/cache/cache_store.dart';

class CachedShareStateRepository implements ShareStateRepository {
  CachedShareStateRepository(this._remote, this._cache);

  final ShareStateRepository _remote;
  final CacheStore _cache;

  static const cacheKey = 'share_state';
  static const fetchedAtKey = 'share_state_fetched_at';

  @override
  Future<ShareState> getShareState() async {
    final state = await _remote.getShareState();
    await _cache.putJson(cacheKey, state.toJson());
    await _cache.putJson(fetchedAtKey, {'at': DateTime.now().toUtc().toIso8601String()});
    return state;
  }

  ShareState? readCached() {
    final json = _cache.getJson(cacheKey);
    if (json == null) return null;
    return ShareState.fromJson(json);
  }

  DateTime? readFetchedAt() {
    final json = _cache.getJson(fetchedAtKey);
    final at = json?['at'];
    if (at is String) return DateTime.tryParse(at);
    return null;
  }

  @override
  Future<List<ShareState>> getShareHistory({required int limit, int? beforeVersion}) {
    return _remote.getShareHistory(limit: limit, beforeVersion: beforeVersion);
  }

  @override
  Stream<ShareState> watchShareState() => _remote.watchShareState();
}
