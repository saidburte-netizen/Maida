import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/settings/data/supabase_account_deletion_repository.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_repository.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_request.dart';

final accountDeletionRepositoryProvider = Provider<AccountDeletionRepository>((
  ref,
) {
  return SupabaseAccountDeletionRepository(ref.watch(supabaseClientProvider));
});

final myAccountDeletionRequestsProvider =
    FutureProvider.autoDispose<List<AccountDeletionRequest>>((ref) {
      return ref.watch(accountDeletionRepositoryProvider).listMyRequests();
    });

final staffAccountDeletionRequestsProvider =
    FutureProvider.autoDispose<List<AccountDeletionRequest>>((ref) {
      return ref.watch(accountDeletionRepositoryProvider).listStaffRequests();
    });
