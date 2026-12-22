import 'package:maida_sacco/core/cache/cache_manager.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/domain/share_state_repository.dart';

class CachedShareStateRepository implements ShareStateRepository {
  CachedShareStateRepository(this._remote, this._cache);

  final ShareStateRepository _remote;
  final CacheManager _cache;

  static const cacheKey = 'share_state';
  static const fetchedAtKey = 'share_state_fetched_at';

  @override
  Future<ShareState> getShareState() async {
    final state = await _remote.getShareState();
    await _cache.putMap(cacheKey, state.toJson());
    await _cache.putTime(fetchedAtKey, DateTime.now().toUtc());
    return state;
  }

  ShareState? readCached() {
    final json = _cache.readMap(cacheKey);
    if (json == null) return null;
    return ShareState.fromJson(json);
  }

  DateTime? readFetchedAt() => _cache.readTime(fetchedAtKey);

  @override
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  }) {
    return _remote.getShareHistory(limit: limit, beforeVersion: beforeVersion);
  }

  @override
  Stream<ShareState> watchShareState() => _remote.watchShareState();

  @override
  Future<SharePricing> getSharePricing() => _remote.getSharePricing();

  @override
  Future<List<SharePricePoint>> listSharePriceHistory({required int limit}) =>
      _remote.listSharePriceHistory(limit: limit);

  @override
  Future<ShareReport> getShareReport({int days = 30}) =>
      _remote.getShareReport(days: days);
}
