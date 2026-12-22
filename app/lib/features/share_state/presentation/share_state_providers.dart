import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/cache/cache_manager.dart';
import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/data/cached_share_state_repository.dart';
import 'package:maida_sacco/features/share_state/data/supabase_share_state_repository.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';

final cacheManagerProvider = Provider<CacheManager>((ref) => CacheManager());

final cacheScopeProvider = FutureProvider<void>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  final cache = ref.watch(cacheManagerProvider);
  if (user != null) await cache.openForUser(user.id);
});

final shareStateRepositoryProvider = Provider<CachedShareStateRepository>((
  ref,
) {
  return CachedShareStateRepository(
    SupabaseShareStateRepository(ref.watch(supabaseClientProvider)),
    ref.watch(cacheManagerProvider),
  );
});

/// Emits whenever the published price snapshot or the underlying share state
/// changes. Realtime is used when available; a 10-second poll keeps the price
/// fresh even when realtime publications are not enabled.
final sharePriceEventsProvider = StreamProvider.autoDispose<int>((ref) {
  final controller = StreamController<int>.broadcast();
  final subscriptions = <StreamSubscription<dynamic>>[];
  var eventCount = 0;

  // Riverpod compares AsyncData values by identity/equality. Repeated `null`
  // events are all equal, so dependents would only refresh once. Emit a new,
  // increasing counter on every event so pricing/history always re-run.
  void emit([dynamic _]) {
    if (!controller.isClosed) controller.add(++eventCount);
  }

  try {
    final client = ref.watch(supabaseClientProvider);
    subscriptions.add(
      client
          .from('share_price_snapshots')
          .stream(primaryKey: const ['id'])
          .listen(emit, onError: (Object _) => emit()),
    );
    subscriptions.add(
      client
          .from('share_state')
          .stream(primaryKey: const ['id'])
          .eq('id', 1)
          .listen(emit, onError: (Object _) => emit()),
    );
  } catch (_) {
    // Realtime is best-effort; polling below is the guaranteed fallback.
  }

  final poll = Timer.periodic(const Duration(seconds: 10), (_) => emit());

  ref.onDispose(() {
    poll.cancel();
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(controller.close());
  });

  return controller.stream;
});

final shareHistoryProvider = FutureProvider.autoDispose<List<ShareState>>((
  ref,
) async {
  final repository = ref.watch(shareStateRepositoryProvider);
  return repository.getShareHistory(limit: 40);
});

final sharePricingProvider = FutureProvider.autoDispose<SharePricing>((
  ref,
) async {
  ref.watch(sharePriceEventsProvider);
  final repository = ref.watch(shareStateRepositoryProvider);
  return repository.getSharePricing();
});

final sharePriceHistoryProvider = FutureProvider.autoDispose
    .family<List<SharePricePoint>, int>((ref, limit) async {
      ref.watch(sharePriceEventsProvider);
      return ref
          .watch(shareStateRepositoryProvider)
          .listSharePriceHistory(limit: limit);
    });

final shareReportProvider = FutureProvider.autoDispose.family<ShareReport, int>(
  (ref, days) async {
    ref.watch(sharePriceEventsProvider);
    return ref.watch(shareStateRepositoryProvider).getShareReport(days: days);
  },
);

/// The change between the live computed price and the most recent different
/// published price. History is newest-first; in live mode the newest snapshot
/// can equal the computed price, so we skip equal values.
final priceChangeProvider = FutureProvider.autoDispose<PriceChange?>((
  ref,
) async {
  final pricing = await ref.watch(sharePricingProvider.future);
  final history = await ref.watch(sharePriceHistoryProvider(30).future);
  for (final point in history) {
    if (Money.parse(point.price) != Money.parse(pricing.computedPrice)) {
      return PriceChange(current: pricing.computedPrice, previous: point.price);
    }
  }
  return null;
});
