import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/kyc/data/supabase_kyc_repository.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_models.dart';
import 'package:maida_sacco/features/kyc/domain/kyc_repository.dart';

final kycRepositoryProvider = Provider<KycRepository>((ref) {
  return SupabaseKycRepository(ref.watch(supabaseClientProvider));
});

final myKycDocumentsProvider =
    FutureProvider.autoDispose<List<KycDocument>>((ref) {
      return ref.watch(kycRepositoryProvider).listMine();
    });

final kycQueueProvider = FutureProvider.autoDispose<List<KycQueueItem>>((ref) {
  return ref.watch(kycRepositoryProvider).queue();
});

final kycQueueForStatusProvider =
    FutureProvider.autoDispose.family<List<KycQueueItem>, String>((ref, status) {
      return ref.watch(kycRepositoryProvider).queue(status: status);
    });
