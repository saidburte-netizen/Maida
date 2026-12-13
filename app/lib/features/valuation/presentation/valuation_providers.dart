import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/valuation/data/supabase_valuation_repository.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_models.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_repository.dart';

final valuationRepositoryProvider = Provider<ValuationRepository>((ref) {
  return SupabaseValuationRepository(ref.watch(supabaseClientProvider));
});

final valuationMetricsProvider = FutureProvider.autoDispose<ValuationMetrics?>((
  ref,
) {
  return ref.watch(valuationRepositoryProvider).metrics();
});

final annualResultsProvider = FutureProvider.autoDispose<List<AnnualResult>>((
  ref,
) {
  return ref.watch(valuationRepositoryProvider).annualResults();
});
