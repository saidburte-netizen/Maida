import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/pools/data/supabase_pool_repository.dart';
import 'package:maida_sacco/features/pools/domain/pool_models.dart';
import 'package:maida_sacco/features/pools/domain/pool_repository.dart';

final poolRepositoryProvider = Provider<PoolRepository>((ref) {
  return SupabasePoolRepository(ref.watch(supabaseClientProvider));
});

final poolOverviewProvider = FutureProvider.autoDispose<PoolOverview>((ref) {
  return ref.watch(poolRepositoryProvider).overview();
});

final poolPoliciesProvider = FutureProvider.autoDispose<List<PoolPolicy>>((
  ref,
) {
  return ref.watch(poolRepositoryProvider).policies();
});

final poolBalanceProblemsProvider =
    FutureProvider.autoDispose<List<PoolBalanceProblem>>((ref) {
      return ref.watch(poolRepositoryProvider).checkBalances();
    });
