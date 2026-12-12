import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/cache/cache_manager.dart';
import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/data/cached_share_state_repository.dart';
import 'package:maida_sacco/features/share_state/data/supabase_share_state_repository.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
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

final shareHistoryProvider = FutureProvider.autoDispose<List<ShareState>>((
  ref,
) async {
  final repository = ref.watch(shareStateRepositoryProvider);
  return repository.getShareHistory(limit: 40);
});

final sharePricingProvider = FutureProvider.autoDispose<SharePricing>((
  ref,
) async {
  final repository = ref.watch(shareStateRepositoryProvider);
  return repository.getSharePricing();
});
