import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/cache_policy.dart';
import '../data/cached_share_state_repository.dart';
import '../domain/share_state.dart';

final shareStateRepositoryProvider = Provider<CachedShareStateRepository>((ref) {
  throw UnimplementedError('Provide CachedShareStateRepository in main/bootstrap');
});

final shareStateControllerProvider = AsyncNotifierProvider<ShareStateController, ShareStateViewData>(
  ShareStateController.new,
);

class ShareStateViewData {
  const ShareStateViewData({required this.state, required this.isStale, required this.fetchedAt});
  final ShareState state;
  final bool isStale;
  final DateTime fetchedAt;
}

class ShareStateController extends AsyncNotifier<ShareStateViewData> {
  static const _policy = CachePolicy();
  Timer? _pollTimer;
  StreamSubscription<ShareState>? _sub;

  @override
  Future<ShareStateViewData> build() async {
    ref.onDispose(() {
      _pollTimer?.cancel();
      _sub?.cancel();
    });
    final repo = ref.read(shareStateRepositoryProvider);
    final cached = repo.readCached();
    final fetchedAt = repo.readFetchedAt();
    if (cached != null && fetchedAt != null) {
      final cacheState = _policy.evaluate(
        fetchedAt: fetchedAt,
        now: DateTime.now().toUtc(),
        cachedVersion: cached.version,
        lastSeenVersion: cached.version,
      );
      if (cacheState != CacheState.expired && cacheState != CacheState.ignore) {
        // Return cached immediately, refresh in background.
        unawaited(_refresh(silent: true));
        _startWatch();
        return ShareStateViewData(
          state: cached,
          isStale: cacheState == CacheState.stale,
          fetchedAt: fetchedAt,
        );
      }
    }
    final fresh = await repo.getShareState();
    _startWatch();
    return ShareStateViewData(state: fresh, isStale: false, fetchedAt: DateTime.now().toUtc());
  }

  Future<void> refresh() => _refresh(silent: false);

  Future<void> _refresh({required bool silent}) async {
    final repo = ref.read(shareStateRepositoryProvider);
    try {
      final fresh = await repo.getShareState();
      final current = state.valueOrNull;
      if (current != null && fresh.version < current.state.version) {
        return; // Ignore version regression.
      }
      state = AsyncData(ShareStateViewData(state: fresh, isStale: false, fetchedAt: DateTime.now().toUtc()));
    } catch (e, st) {
      if (!silent || state.valueOrNull == null) {
        state = AsyncError(e, st);
      } else {
        final current = state.valueOrNull!;
        state = AsyncData(ShareStateViewData(state: current.state, isStale: true, fetchedAt: current.fetchedAt));
      }
    }
  }

  void _startWatch() {
    final repo = ref.read(shareStateRepositoryProvider);
    _sub?.cancel();
    _sub = repo.watchShareState().listen((s) {
      final current = state.valueOrNull;
      if (current != null && s.version < current.state.version) return;
      state = AsyncData(ShareStateViewData(state: s, isStale: false, fetchedAt: DateTime.now().toUtc()));
    }, onError: (_, __) {
      _startPollingFallback();
    });
    _startPollingFallback();
  }

  void _startPollingFallback() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh(silent: true));
  }
}
