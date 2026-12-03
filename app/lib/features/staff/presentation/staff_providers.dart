import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/supabase_provider.dart';
import '../data/supabase_staff_repository.dart';
import '../domain/staff_models.dart';
import '../domain/staff_repository.dart';

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  return SupabaseStaffRepository(ref.watch(supabaseClientProvider));
});

final pendingRequestsProvider =
    FutureProvider.autoDispose<List<PendingPurchaseRequest>>((ref) {
      return ref.watch(staffRepositoryProvider).listPendingRequests();
    });

final approvalsProvider = FutureProvider.autoDispose<List<StaffApproval>>((
  ref,
) {
  return ref.watch(staffRepositoryProvider).listApprovals();
});

final memberQueueProvider = FutureProvider.autoDispose<List<MemberQueueItem>>((
  ref,
) {
  return ref.watch(staffRepositoryProvider).listMemberQueue();
});

final balanceCheckProvider =
    FutureProvider.autoDispose<List<BalanceCheckFailure>>((ref) {
      return ref.watch(staffRepositoryProvider).checkBalances();
    });

final auditLogProvider = FutureProvider.autoDispose<List<AuditEntry>>((ref) {
  return ref.watch(staffRepositoryProvider).listAuditLog(limit: 100);
});
