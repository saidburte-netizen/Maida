import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/staff/data/supabase_staff_repository.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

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

final kycReviewQueueProvider = FutureProvider.autoDispose<List<KycReviewItem>>((
  ref,
) {
  return ref.watch(staffRepositoryProvider).listKycReviewQueue();
});

final balanceCheckProvider =
    FutureProvider.autoDispose<List<BalanceCheckFailure>>((ref) {
      return ref.watch(staffRepositoryProvider).checkBalances();
    });

final auditLogProvider = FutureProvider.autoDispose<List<AuditEntry>>((ref) {
  return ref.watch(staffRepositoryProvider).listAuditLog(limit: 100);
});

final adminSettingsProvider = FutureProvider.autoDispose<List<AdminSetting>>((
  ref,
) {
  return ref.watch(staffRepositoryProvider).listAdminSettings();
});

final dutiesProvider = FutureProvider.autoDispose<List<StaffDuty>>((ref) {
  return ref.watch(staffRepositoryProvider).listDuties();
});

final staffListProvider = FutureProvider.autoDispose<List<StaffMember>>((ref) {
  return ref.watch(staffRepositoryProvider).listStaff();
});

final staffPerformanceProvider =
    FutureProvider.autoDispose<List<StaffPerformance>>((ref) {
      return ref.watch(staffRepositoryProvider).performance();
    });
