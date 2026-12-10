import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

class FakeStaffRepository implements StaffRepository {
  List<PendingPurchaseRequest> pending = <PendingPurchaseRequest>[];
  List<StaffApproval> approvals = <StaffApproval>[];
  List<MemberQueueItem> queue = <MemberQueueItem>[];
  List<BalanceCheckFailure> balances = <BalanceCheckFailure>[];
  List<AuditEntry> audit = <AuditEntry>[];
  List<StaffDuty> duties = <StaffDuty>[];
  List<StaffMember> staff = <StaffMember>[];
  List<StaffPerformance> performanceRows = <StaffPerformance>[];
  List<AdminSetting> settings = <AdminSetting>[];
  final Map<String, Object> settingUpdates = <String, Object>{};
  Object? error;
  int confirmCalls = 0;
  final List<String> idempotencyKeys = <String>[];

  @override
  Future<void> approvePending(String approvalId) async {}

  @override
  Future<List<StaffApproval>> listApprovals() async => approvals;

  @override
  Future<List<AuditEntry>> listAuditLog({
    required int limit,
    String? beforeId,
  }) async => audit;

  @override
  Future<List<AdminSetting>> listAdminSettings() async => settings;

  @override
  Future<void> updateSetting({
    required String key,
    required Object value,
  }) async {
    settingUpdates[key] = value;
  }

  @override
  Future<List<BalanceCheckFailure>> checkBalances() async => balances;

  @override
  Future<void> confirmPurchase({
    required String requestId,
    required String cashReceived,
    required String paymentRef,
    required String idempotencyKey,
  }) async {
    confirmCalls++;
    idempotencyKeys.add(idempotencyKey);
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
  }

  @override
  Future<String?> createIdPhotoSignedUrl(String path) async =>
      'https://example.test/$path';

  @override
  Future<void> decideKycRegistration({
    required String submissionId,
    required String decision,
    String? reason,
  }) async {}

  @override
  Future<KycReviewDetail> getKycSubmissionDetail(String submissionId) async =>
      const KycReviewDetail(
        memberName: '',
        memberNo: '',
        status: '',
        documents: [],
      );

  @override
  Future<void> increaseAuthorizedShares({
    required int additional,
    required String reason,
  }) async {}

  @override
  Future<List<MemberQueueItem>> listMemberQueue() async => queue;

  @override
  Future<List<KycReviewItem>> listKycReviewQueue({
    String filter = 'all',
    int page = 0,
  }) async => const [];

  @override
  Future<List<PendingPurchaseRequest>> listPendingRequests() async => pending;

  @override
  Future<void> postCashEntry({
    required String category,
    required String direction,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {}

  @override
  Future<void> redeemShares({
    required String memberId,
    required int shares,
    required String idempotencyKey,
  }) async {}

  @override
  Future<void> rejectPending({
    required String approvalId,
    required String reason,
  }) async {}

  @override
  Future<void> rejectPurchase({
    required String requestId,
    required String reason,
  }) async {}

  @override
  Future<void> reviewMember({
    required String memberId,
    required String decision,
    required String note,
  }) async {}

  @override
  Future<void> reviewKycDocument({
    required String documentId,
    required String decision,
    String? reason,
  }) async {}

  @override
  Future<void> setOfferPrice({
    required String newPrice,
    required String reason,
  }) async {}

  @override
  Future<List<StaffDuty>> listDuties() async => duties;

  @override
  Future<List<StaffMember>> listStaff({String? query}) async {
    final needle = query?.trim().toLowerCase();
    if (needle == null || needle.isEmpty) return staff;
    return staff
        .where(
          (item) =>
              item.displayName.toLowerCase().contains(needle) ||
              (item.phone ?? '').contains(needle) ||
              item.roles.any((role) => role.contains(needle)),
        )
        .toList();
  }

  @override
  Future<List<StaffPerformance>> performance({
    DateTime? from,
    DateTime? to,
  }) async => performanceRows;

  @override
  Future<void> upsertStaffProfile({
    required String userId,
    required String displayName,
    String? title,
    String? phone,
    bool active = true,
  }) async {}

  @override
  Future<void> assignDuty({
    required String userId,
    required String dutyCode,
  }) async {}

  @override
  Future<void> endDuty({
    required String userId,
    required String dutyCode,
  }) async {}

  @override
  Future<void> deactivateStaff(String userId) async {}

  @override
  Future<void> createStaff({
    required String phone,
    required String password,
    required String displayName,
    required String title,
    required String role,
  }) async {}
}
