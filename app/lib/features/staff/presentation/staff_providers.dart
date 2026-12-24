import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/data/supabase_staff_repository.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  return SupabaseStaffRepository(ref.watch(supabaseClientProvider));
});

final pendingRequestsProvider =
    FutureProvider.autoDispose<List<PendingPurchaseRequest>>((ref) {
      ref.watch(sharePriceEventsProvider);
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

final verifiedMembersProvider =
    FutureProvider.autoDispose<List<VerifiedMember>>((ref) {
      ref.watch(sharePriceEventsProvider);
      return ref.watch(staffRepositoryProvider).listVerifiedMembers();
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

final staffListProvider = FutureProvider.autoDispose<List<StaffMember>>((ref) {
  return ref.watch(staffRepositoryProvider).listStaff();
});

final memberSearchProvider = FutureProvider.autoDispose
    .family<List<StaffSearchMember>, String>((ref, query) {
      if (query.trim().isEmpty) return Future.value(const []);
      return ref.watch(staffRepositoryProvider).searchMembers(query);
    });

final myTasksProvider = FutureProvider.autoDispose
    .family<StaffTaskBoard, ({String? queue, String? status})>((ref, filter) {
      return ref
          .watch(staffRepositoryProvider)
          .listMyTasks(queue: filter.queue, status: filter.status);
    });

final adminTasksProvider = FutureProvider.autoDispose<StaffTaskBoard>((ref) {
  return ref.watch(staffRepositoryProvider).listAdminTasks();
});

final accountingCashLedgerProvider =
    FutureProvider.autoDispose<List<CashLedgerEntry>>((ref) {
      return ref.watch(staffRepositoryProvider).listCashLedger(limit: 100);
    });

final staffPerformanceProvider =
    FutureProvider.autoDispose<List<StaffPerformance>>((ref) async {
      final response = await ref
          .watch(supabaseClientProvider)
          .rpc<dynamic>('get_staff_performance');
      if (response is! List) throw const ServerFailure();
      return response
          .whereType<Map>()
          .map((row) => StaffPerformance.fromJson(row.cast<String, dynamic>()))
          .toList();
    });

final adminSettingsProvider = FutureProvider.autoDispose<List<AdminSetting>>((
  ref,
) async {
  final response = await ref
      .watch(supabaseClientProvider)
      .rpc<dynamic>('get_admin_settings');
  if (response is! List) throw const ServerFailure();
  return response
      .whereType<Map>()
      .map((row) => AdminSetting.fromJson(row.cast<String, dynamic>()))
      .toList();
});
