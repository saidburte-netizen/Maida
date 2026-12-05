import 'staff_models.dart';

abstract class StaffRepository {
  Future<List<PendingPurchaseRequest>> listPendingRequests();
  Future<void> confirmPurchase({
    required String requestId,
    required String cashReceived,
    required String paymentRef,
    required String idempotencyKey,
  });
  Future<void> rejectPurchase({
    required String requestId,
    required String reason,
  });
  Future<void> postCashEntry({
    required String category,
    required String direction,
    required String amount,
    required String memo,
    required String idempotencyKey,
  });
  Future<void> redeemShares({
    required String memberId,
    required int shares,
    required String idempotencyKey,
  });
  Future<List<StaffApproval>> listApprovals();
  Future<void> approvePending(String approvalId);
  Future<void> rejectPending({
    required String approvalId,
    required String reason,
  });
  Future<void> setOfferPrice({
    required String newPrice,
    required String reason,
  });
  Future<void> increaseAuthorizedShares({
    required int additional,
    required String reason,
  });
  Future<void> reviewMember({
    required String memberId,
    required String decision,
    required String note,
  });
  Future<List<MemberQueueItem>> listMemberQueue();
  Future<List<BalanceCheckFailure>> checkBalances();
  Future<List<AuditEntry>> listAuditLog({required int limit, String? beforeId});
  Future<List<AdminSetting>> listAdminSettings();
  Future<void> updateSetting({required String key, required Object value});
  Future<String?> createIdPhotoSignedUrl(String path);
  Future<List<StaffDuty>> listDuties();
  Future<List<StaffMember>> listStaff({String? query});
  Future<List<StaffPerformance>> performance({DateTime? from, DateTime? to});
  Future<void> upsertStaffProfile({
    required String userId,
    required String displayName,
    String? title,
    String? phone,
    bool active = true,
  });
  Future<void> assignDuty({required String userId, required String dutyCode});
  Future<void> endDuty({required String userId, required String dutyCode});
  Future<void> deactivateStaff(String userId);
  Future<void> createStaff({
    required String phone,
    required String password,
    required String displayName,
    required String title,
    required String role,
  });
}
