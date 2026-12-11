import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

class FakeStaffRepository implements StaffRepository {
  List<PendingPurchaseRequest> pending = <PendingPurchaseRequest>[];
  List<StaffApproval> approvals = <StaffApproval>[];
  List<MemberQueueItem> queue = <MemberQueueItem>[];
  List<BalanceCheckFailure> balances = <BalanceCheckFailure>[];
  List<AuditEntry> audit = <AuditEntry>[];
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
  Future<List<ProfitDistribution>> listProfitDistributions() async => const [];

  @override
  Future<ProfitDistributionReport> getProfitDistribution(String id) async {
    throw UnimplementedError();
  }

  @override
  Future<void> createProfitDistribution({
    required String label,
    required String totalProfit,
    String? note,
  }) async {}

  @override
  Future<void> publishSharePrice({String reason = 'manual'}) async {}

  @override
  Future<void> updateSetting({
    required String key,
    required Object value,
  }) async {}

  @override
  Future<List<CashLedgerEntry>> listCashLedger({int limit = 50}) async =>
      const [];
}
