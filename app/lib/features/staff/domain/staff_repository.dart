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
  Future<String?> createIdPhotoSignedUrl(String path);
  Future<List<KycReviewItem>> listKycReviewQueue({
    String filter = 'all',
    int page = 0,
  });
  Future<KycReviewDetail> getKycSubmissionDetail(String submissionId);
  Future<void> reviewKycDocument({
    required String documentId,
    required String decision,
    String? reason,
  });
  Future<void> decideKycRegistration({
    required String submissionId,
    required String decision,
    String? reason,
    List<String>? documentIds,
  });

  Future<List<ProfitDistribution>> listProfitDistributions();
  Future<ProfitDistributionReport> getProfitDistribution(String id);
  Future<void> createProfitDistribution({
    required String label,
    required String totalProfit,
    String? note,
  });

  Future<void> publishSharePrice({String reason = 'manual'});
  Future<void> updateSetting({required String key, required Object value});
  Future<List<CashLedgerEntry>> listCashLedger({int limit = 50});

  /// Admin cash/share exchange at the live share price.
  Future<List<VerifiedMember>> listVerifiedMembers();
  Future<ExchangeQuote> adminQuoteExchange({String? amount, int? shares});
  Future<ExchangeResult> adminIssueShares({
    required String memberId,
    required int shares,
    required String paymentRef,
    required String idempotencyKey,
  });
  Future<ExchangeResult> adminRedeemShares({
    required String memberId,
    required int shares,
    required String paymentRef,
    required String idempotencyKey,
  });

  /// Removes pooled cash that is not backed by sold shares.
  Future<ClearCashResult> adminClearUnbackedCash({
    required String memo,
    required String idempotencyKey,
  });

  /// Adjusts the live share price with a required audit reason.
  Future<SharePriceEditResult> adminSetSharePrice({
    required String targetPrice,
    required String reason,
    required String idempotencyKey,
  });
}
