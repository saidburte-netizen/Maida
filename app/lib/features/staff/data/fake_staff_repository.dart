import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

class FakeStaffRepository implements StaffRepository {
  List<PendingPurchaseRequest> pending = <PendingPurchaseRequest>[];
  List<StaffApproval> approvals = <StaffApproval>[];
  List<MemberQueueItem> queue = <MemberQueueItem>[];
  List<BalanceCheckFailure> balances = <BalanceCheckFailure>[];
  List<AuditEntry> audit = <AuditEntry>[];
  List<VerifiedMember> verifiedMembers = <VerifiedMember>[];
  ExchangeQuote quote = const ExchangeQuote(
    pricePerShare: '100.00',
    shares: 2,
    amount: '200.00',
    remainder: '50.75',
    pooledCash: '0.00',
    soldShares: 0,
    remainingShares: 1000,
  );
  Object? error;
  Object? exchangeError;
  Object? quoteError;
  int exchangeFailuresRemaining = 0;
  int confirmCalls = 0;
  int rejectCalls = 0;
  String? lastRequestId;
  String? lastCashReceived;
  String? lastPaymentRef;
  String? lastRejectReason;
  int quoteCalls = 0;
  int clearCashCalls = 0;
  ClearCashResult clearCashResult = const ClearCashResult(
    cleared: '10.00',
    cashLedgerId: 'cash-ledger-1',
  );
  Object? clearCashError;
  final List<String> clearCashKeys = <String>[];
  int priceEditCalls = 0;
  String? lastPriceTarget;
  String? lastPriceReason;
  SharePriceEditResult priceEditResult = const SharePriceEditResult(
    price: '125.00',
    previousPrice: '100.00',
    method: 'offer_price',
    netOtherAssets: '0.00',
  );
  Object? priceEditError;
  final List<String> priceEditKeys = <String>[];
  int shareAmountCalls = 0;
  int? lastShareAmountShares;
  String? lastShareAmountValue;
  String? lastShareAmountReason;
  ShareAmountValueResult shareAmountResult = const ShareAmountValueResult(
    authorizedShares: 2000,
    totalValue: '300000.00',
    price: '150.00',
    previousAuthorizedShares: 1000,
    previousPrice: '100.00',
    previousTotalValue: '100000.00',
    method: 'offer_price',
    netOtherAssets: '0.00',
    soldShares: 0,
  );
  Object? shareAmountError;
  final List<String> shareAmountKeys = <String>[];
  final List<String> idempotencyKeys = <String>[];
  final List<ExchangeCall> exchangeCalls = <ExchangeCall>[];
  List<StaffMember> staff = <StaffMember>[];
  List<StaffSearchMember> memberSearchResults = <StaffSearchMember>[];
  List<StaffTask> tasks = <StaffTask>[];
  StaffTaskBoard taskBoard = const StaffTaskBoard(items: []);
  int createStaffCalls = 0;
  int updateStaffCalls = 0;
  int resetPasswordCalls = 0;
  String? lastUpdatedStaffId;
  String? lastUpdatedRole;
  bool? lastUpdatedActive;
  String? lastStaffPassword;
  String? lastCreatedStaffEmail;
  String? lastCreatedStaffPassword;
  String? lastCreatedStaffRole;
  String? lastTaskStatus;

  void _maybeFailExchange() {
    if (exchangeFailuresRemaining > 0) {
      exchangeFailuresRemaining--;
      final e = exchangeError ?? Exception('exchange failed');
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
  }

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
    lastRequestId = requestId;
    lastCashReceived = cashReceived;
    lastPaymentRef = paymentRef;
    idempotencyKeys.add(idempotencyKey);
    if (error != null) {
      final e = error!;
      if (e is Exception || e is Error) throw e;
      throw Exception(e);
    }
  }

  @override
  Future<ClearCashResult> adminClearUnbackedCash({
    required String memo,
    required String idempotencyKey,
  }) async {
    clearCashCalls++;
    clearCashKeys.add(idempotencyKey);
    if (clearCashError != null) throw clearCashError!;
    return clearCashResult;
  }

  @override
  Future<SharePriceEditResult> adminSetSharePrice({
    required String targetPrice,
    required String reason,
    required String idempotencyKey,
  }) async {
    priceEditCalls++;
    lastPriceTarget = targetPrice;
    lastPriceReason = reason;
    priceEditKeys.add(idempotencyKey);
    if (priceEditError != null) throw priceEditError!;
    return priceEditResult;
  }

  @override
  Future<ShareAmountValueResult> adminSetShareAmountAndValue({
    required int totalShares,
    required String totalValue,
    required String reason,
    required String idempotencyKey,
  }) async {
    shareAmountCalls++;
    lastShareAmountShares = totalShares;
    lastShareAmountValue = totalValue;
    lastShareAmountReason = reason;
    shareAmountKeys.add(idempotencyKey);
    if (shareAmountError != null) throw shareAmountError!;
    return shareAmountResult;
  }

  @override
  Future<String?> createIdPhotoSignedUrl(String path) async =>
      'https://example.test/$path';

  @override
  Future<void> decideKycRegistration({
    required String submissionId,
    required String decision,
    String? reason,
    List<String>? documentIds,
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
  }) async {
    rejectCalls++;
    lastRequestId = requestId;
    lastRejectReason = reason;
  }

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

  @override
  Future<List<VerifiedMember>> listVerifiedMembers() async => verifiedMembers;

  @override
  Future<ExchangeQuote> adminQuoteExchange({
    String? amount,
    int? shares,
  }) async {
    quoteCalls++;
    if (quoteError != null) throw quoteError!;
    return quote;
  }

  @override
  Future<ExchangeResult> adminIssueShares({
    required String memberId,
    required int shares,
    required String paymentRef,
    required String idempotencyKey,
  }) async {
    exchangeCalls.add(
      ExchangeCall('issue', memberId, shares, paymentRef, idempotencyKey),
    );
    _maybeFailExchange();
    return ExchangeResult(
      shares: shares,
      amount: quote.amount,
      pricePerShare: quote.pricePerShare,
      version: 2,
    );
  }

  @override
  Future<ExchangeResult> adminRedeemShares({
    required String memberId,
    required int shares,
    required String paymentRef,
    required String idempotencyKey,
  }) async {
    exchangeCalls.add(
      ExchangeCall('redeem', memberId, shares, paymentRef, idempotencyKey),
    );
    _maybeFailExchange();
    return ExchangeResult(
      shares: shares,
      amount: quote.amount,
      pricePerShare: quote.pricePerShare,
      version: 3,
    );
  }

  @override
  Future<List<StaffMember>> listStaff() async => staff;

  @override
  Future<void> createStaff({
    required String email,
    String? phone,
    required String password,
    required String displayName,
    String? title,
    required String role,
  }) async {
    createStaffCalls++;
    lastCreatedStaffEmail = email;
    lastCreatedStaffPassword = password;
    lastCreatedStaffRole = role;
    staff = [
      ...staff,
      StaffMember(
        userId: 'staff-${staff.length + 1}',
        displayName: displayName,
        title: title,
        phone: phone,
        email: email,
        active: true,
        roles: [role],
      ),
    ];
  }

  @override
  Future<void> updateStaff({
    required String userId,
    required String displayName,
    String? title,
    String? phone,
    String? role,
    required bool active,
  }) async {
    updateStaffCalls++;
    lastUpdatedStaffId = userId;
    lastUpdatedRole = role;
    lastUpdatedActive = active;
    staff = [
      for (final member in staff)
        if (member.userId == userId)
          StaffMember(
            userId: member.userId,
            displayName: displayName,
            title: title,
            phone: phone,
            email: member.email,
            lastSignInAt: member.lastSignInAt,
            active: active,
            roles: role == null ? member.roles : [role],
          )
        else
          member,
    ];
  }

  @override
  Future<void> resetPassword({
    required String userId,
    required String password,
  }) async {
    resetPasswordCalls++;
    lastStaffPassword = password;
  }

  @override
  Future<List<StaffSearchMember>> searchMembers(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return memberSearchResults
        .where(
          (member) =>
              member.fullName.toLowerCase().contains(q) ||
              member.memberNo.toLowerCase().contains(q) ||
              (member.email?.toLowerCase().contains(q) ?? false) ||
              (member.phone?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }

  @override
  Future<StaffTaskBoard> listMyTasks({
    String? queue,
    String? status,
    int limit = 100,
  }) async {
    var items = tasks.isEmpty ? taskBoard.items : tasks;
    if (queue != null) items = items.where((t) => t.queue == queue).toList();
    if (status != null) items = items.where((t) => t.status == status).toList();
    return StaffTaskBoard(
      items: items.take(limit).toList(),
      queueCounts: taskBoard.queueCounts,
      statusCounts: taskBoard.statusCounts,
      total: items.length,
    );
  }

  @override
  Future<StaffTaskBoard> listAdminTasks({int limit = 100}) async => taskBoard;

  @override
  Future<void> adminAssignTask({
    required String assigneeId,
    required String queue,
    required String title,
    String? description,
    required String priority,
    required String idempotencyKey,
  }) async {
    tasks = [
      ...tasks,
      StaffTask(
        id: 'task-${tasks.length + 1}',
        assigneeId: assigneeId,
        queue: queue,
        title: title,
        description: description,
        priority: priority,
        status: 'open',
      ),
    ];
  }

  @override
  Future<void> updateMyTask({
    required String taskId,
    required String status,
  }) async {
    lastTaskStatus = status;
    tasks = [
      for (final task in tasks)
        if (task.id == taskId)
          StaffTask(
            id: task.id,
            assigneeId: task.assigneeId,
            assigneeName: task.assigneeName,
            assigneeEmail: task.assigneeEmail,
            queue: task.queue,
            title: task.title,
            description: task.description,
            priority: task.priority,
            status: status,
            createdAt: task.createdAt,
            updatedAt: task.updatedAt,
            startedAt: task.startedAt,
            completedAt: task.completedAt,
          )
        else
          task,
    ];
  }

  @override
  Future<void> adminCancelTask(String taskId) async {
    await updateMyTask(taskId: taskId, status: 'cancelled');
  }
}

class ExchangeCall {
  const ExchangeCall(
    this.kind,
    this.memberId,
    this.shares,
    this.paymentRef,
    this.idempotencyKey,
  );

  final String kind;
  final String memberId;
  final int shares;
  final String paymentRef;
  final String idempotencyKey;
}
