import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/cache_manager.dart';
import '../../../core/network/supabase_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/cached_share_state_repository.dart';
import '../data/supabase_share_state_repository.dart';
import '../domain/share_state.dart';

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
