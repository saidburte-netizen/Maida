import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/cache/cache_policy.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'share_state_providers.dart';

final shareStateControllerProvider =
    AsyncNotifierProvider<ShareStateController, ShareStateViewData>(
      ShareStateController.new,
    );

class ShareStateViewData {
  const ShareStateViewData({
    required this.state,
    required this.isStale,
    required this.fetchedAt,
  });

  final ShareState state;
  final bool isStale;
  final DateTime fetchedAt;
}

class ShareStateController extends AsyncNotifier<ShareStateViewData> {
  static const _policy = CachePolicy();
  Timer? _pollTimer;
  StreamSubscription<ShareState>? _subscription;
  int? _lastVersion;

  @override
  Future<ShareStateViewData> build() async {
    ref.onDispose(() {
      _pollTimer?.cancel();
      _subscription?.cancel();
    });
    await ref.watch(cacheScopeProvider.future);
    final repository = ref.read(shareStateRepositoryProvider);
    final cached = repository.readCached();
    final fetchedAt = repository.readFetchedAt();
    if (cached != null && fetchedAt != null) {
      _lastVersion = cached.version;
      final cacheState = _policy.evaluate(
        fetchedAt: fetchedAt,
        now: DateTime.now().toUtc(),
        cachedVersion: cached.version,
        lastSeenVersion: _lastVersion,
      );
      if (cacheState != CacheState.expired && cacheState != CacheState.ignore) {
        unawaited(_refresh(silent: true));
        _startWatch();
        return ShareStateViewData(
          state: cached,
          isStale: cacheState == CacheState.stale,
          fetchedAt: fetchedAt,
        );
      }
    }
    final fresh = await repository.getShareState();
    _lastVersion = fresh.version;
    _startWatch();
    return ShareStateViewData(
      state: fresh,
      isStale: false,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  Future<void> refresh() => _refresh(silent: false);

  Future<void> _refresh({required bool silent}) async {
    final repository = ref.read(shareStateRepositoryProvider);
    try {
      final fresh = await repository.getShareState();
      if (!_acceptVersion(fresh.version)) return;
      _lastVersion = fresh.version;
      state = AsyncData(
        ShareStateViewData(
          state: fresh,
          isStale: false,
          fetchedAt: DateTime.now().toUtc(),
        ),
      );
    } catch (error, stack) {
      final current = state.valueOrNull;
      if (!silent || current == null) {
        state = AsyncError(error, stack);
      } else {
        state = AsyncData(
          ShareStateViewData(
            state: current.state,
            isStale: true,
            fetchedAt: current.fetchedAt,
          ),
        );
      }
    }
  }

  bool _acceptVersion(int version) {
    final last = _lastVersion;
    return last == null || version >= last;
  }

  void _startWatch() {
    final repository = ref.read(shareStateRepositoryProvider);
    _subscription?.cancel();
    _subscription = repository.watchShareState().listen(
      (next) {
        if (!_acceptVersion(next.version)) return;
        _lastVersion = next.version;
        state = AsyncData(
          ShareStateViewData(
            state: next,
            isStale: false,
            fetchedAt: DateTime.now().toUtc(),
          ),
        );
      },
      onError: (Object _, StackTrace __) {
        _startPollingFallback();
      },
    );
    _startPollingFallback();
  }

  void _startPollingFallback() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refresh(silent: true),
    );
  }
}
