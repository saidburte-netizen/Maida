class PendingPurchaseRequest {
  const PendingPurchaseRequest({
    required this.id,
    required this.shares,
    this.memberId,
    this.memberNo,
    this.fullName,
    this.pricePerShare,
    this.amount,
    this.cashReceived,
    this.paymentRef,
    this.createdAt,
  });

  factory PendingPurchaseRequest.fromJson(Map<String, dynamic> json) {
    return PendingPurchaseRequest(
      id: (json['request_id'] ?? json['id'] ?? '').toString(),
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      memberId: json['member_id'] as String?,
      memberNo: json['member_no'] as String?,
      fullName: json['full_name'] as String?,
      pricePerShare: json['price_per_share']?.toString(),
      amount: json['amount']?.toString(),
      cashReceived: json['cash_received']?.toString(),
      paymentRef: json['payment_ref'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final int shares;
  final String? memberId;
  final String? memberNo;
  final String? fullName;
  final String? pricePerShare;
  final String? amount;
  final String? cashReceived;
  final String? paymentRef;
  final DateTime? createdAt;
}

class StaffApproval {
  const StaffApproval({
    required this.id,
    required this.action,
    required this.status,
    required this.payload,
    this.requestedBy,
    this.createdAt,
  });

  factory StaffApproval.fromJson(Map<String, dynamic> json) {
    return StaffApproval(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      payload: (json['payload'] as Map?)?.cast<String, dynamic>() ?? const {},
      requestedBy: json['requested_by'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String action;
  final String status;
  final Map<String, dynamic> payload;
  final String? requestedBy;
  final DateTime? createdAt;
}

class MemberQueueItem {
  const MemberQueueItem({
    required this.id,
    required this.memberNo,
    required this.fullName,
    this.phone,
    this.town,
    this.occupation,
    this.idPhotoPath,
    this.createdAt,
  });

  factory MemberQueueItem.fromJson(Map<String, dynamic> json) {
    return MemberQueueItem(
      id: json['id'] as String? ?? '',
      memberNo: json['member_no'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      phone: json['phone'] as String?,
      town: json['town'] as String?,
      occupation: json['occupation'] as String?,
      idPhotoPath: json['id_photo_path'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String memberNo;
  final String fullName;
  final String? phone;
  final String? town;
  final String? occupation;
  final String? idPhotoPath;
  final DateTime? createdAt;
}

class KycReviewItem {
  const KycReviewItem({
    required this.id,
    required this.memberId,
    required this.memberNo,
    required this.fullName,
    required this.version,
    required this.status,
    required this.ageHours,
    this.submittedAt,
  });

  factory KycReviewItem.fromJson(Map<String, dynamic> json) {
    return KycReviewItem(
      id: json['id'] as String? ?? '',
      memberId: json['member_id'] as String? ?? '',
      memberNo: json['member_no'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      status: json['status'] as String? ?? 'submitted',
      ageHours: (json['age_hours'] as num?)?.toInt() ?? 0,
      submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? ''),
    );
  }

  final String id;
  final String memberId;
  final String memberNo;
  final String fullName;
  final int version;
  final String status;
  final int ageHours;
  final DateTime? submittedAt;
}

class KycReviewDocument {
  const KycReviewDocument({
    required this.id,
    required this.type,
    required this.status,
    required this.signedUrl,
    this.rejectReason,
  });

  factory KycReviewDocument.fromJson(Map<String, dynamic> json) {
    return KycReviewDocument(
      id: json['id'] as String? ?? '',
      type: json['doc_type'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      signedUrl: json['signed_url'] as String? ?? '',
      rejectReason: json['reject_reason'] as String?,
    );
  }

  final String id;
  final String type;
  final String status;
  final String signedUrl;
  final String? rejectReason;
}

class KycReviewDetail {
  const KycReviewDetail({
    required this.memberName,
    required this.memberNo,
    required this.status,
    required this.documents,
  });

  factory KycReviewDetail.fromJson(Map<String, dynamic> json) {
    final submission = (json['submission'] as Map?)?.cast<String, dynamic>();
    final member = (json['member'] as Map?)?.cast<String, dynamic>();
    final documents = (json['documents'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => KycReviewDocument.fromJson(item.cast<String, dynamic>()))
        .toList();
    return KycReviewDetail(
      memberName: member?['full_name'] as String? ?? '',
      memberNo: member?['member_no'] as String? ?? '',
      status: submission?['status'] as String? ?? '',
      documents: documents,
    );
  }

  final String memberName;
  final String memberNo;
  final String status;
  final List<KycReviewDocument> documents;
}

class BalanceCheckFailure {
  const BalanceCheckFailure({
    required this.checkCode,
    required this.expected,
    required this.actual,
  });

  factory BalanceCheckFailure.fromJson(Map<String, dynamic> json) {
    return BalanceCheckFailure(
      checkCode: json['check_code'] as String? ?? 'unknown',
      expected: json['expected']?.toString() ?? '',
      actual: json['actual']?.toString() ?? '',
    );
  }

  final String checkCode;
  final String expected;
  final String actual;
}

class StaffDuty {
  const StaffDuty({required this.code, required this.title, this.description});

  factory StaffDuty.fromJson(Map<String, dynamic> json) {
    return StaffDuty(
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
    );
  }

  final String code;
  final String title;
  final String? description;
}

class StaffMember {
  const StaffMember({
    required this.userId,
    required this.displayName,
    required this.active,
    this.title,
    this.phone,
    this.email,
    this.lastSignInAt,
    this.roles = const [],
    this.duties = const [],
  });

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final rawDuties = json['duties'];
    return StaffMember(
      userId: json['user_id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      title: json['title'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      lastSignInAt: DateTime.tryParse(json['last_sign_in_at'] as String? ?? ''),
      active: json['active'] as bool? ?? true,
      roles: rawRoles is List
          ? rawRoles.whereType<String>().toList()
          : const [],
      duties: rawDuties is List
          ? rawDuties
                .whereType<Map>()
                .map((item) => StaffDuty.fromJson(item.cast<String, dynamic>()))
                .toList()
          : const [],
    );
  }

  final String userId;
  final String displayName;
  final String? title;
  final String? phone;
  final String? email;
  final DateTime? lastSignInAt;
  final bool active;
  final List<String> roles;
  final List<StaffDuty> duties;

  bool matches(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    return displayName.toLowerCase().contains(query) ||
        (email?.toLowerCase().contains(query) ?? false) ||
        (phone?.toLowerCase().contains(query) ?? false) ||
        roles.any((role) => role.toLowerCase().contains(query));
  }
}

class StaffTask {
  const StaffTask({
    required this.id,
    required this.assigneeId,
    required this.queue,
    required this.title,
    required this.priority,
    required this.status,
    this.description,
    this.assigneeName,
    this.assigneeEmail,
    this.createdAt,
    this.updatedAt,
    this.startedAt,
    this.completedAt,
  });

  factory StaffTask.fromJson(Map<String, dynamic> json) {
    return StaffTask(
      id: json['id'] as String? ?? '',
      assigneeId: json['assignee_id'] as String? ?? '',
      assigneeName: json['assignee_name'] as String?,
      assigneeEmail: json['assignee_email'] as String?,
      queue: json['queue'] as String? ?? 'general',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      priority: json['priority'] as String? ?? 'normal',
      status: json['status'] as String? ?? 'open',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      startedAt: DateTime.tryParse(json['started_at'] as String? ?? ''),
      completedAt: DateTime.tryParse(json['completed_at'] as String? ?? ''),
    );
  }

  final String id;
  final String assigneeId;
  final String? assigneeName;
  final String? assigneeEmail;
  final String queue;
  final String title;
  final String? description;
  final String priority;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  bool get isOpen => status == 'open' || status == 'in_progress';
}

class StaffTaskBoard {
  const StaffTaskBoard({
    required this.items,
    this.queueCounts = const {},
    this.statusCounts = const {},
    this.total = 0,
  });

  factory StaffTaskBoard.fromJson(Map<String, dynamic> json) {
    return StaffTaskBoard(
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => StaffTask.fromJson(item.cast<String, dynamic>()))
          .toList(),
      queueCounts: _counts(json['queue_counts']),
      statusCounts: _counts(json['status_counts']),
      total:
          (json['total'] as num?)?.toInt() ??
          (json['items'] as List? ?? const []).length,
    );
  }

  final List<StaffTask> items;
  final Map<String, int> queueCounts;
  final Map<String, int> statusCounts;
  final int total;

  int get activeCount =>
      (statusCounts['open'] ?? 0) + (statusCounts['in_progress'] ?? 0);

  static Map<String, int> _counts(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        entry.key.toString(): (entry.value as num?)?.toInt() ?? 0,
    };
  }
}

class StaffSearchMember {
  const StaffSearchMember({
    required this.id,
    required this.memberNo,
    required this.fullName,
    this.email,
    this.phone,
    this.status,
  });

  factory StaffSearchMember.fromJson(Map<String, dynamic> json) {
    return StaffSearchMember(
      id: json['id'] as String? ?? '',
      memberNo: json['member_no'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      status: json['status'] as String?,
    );
  }

  final String id;
  final String memberNo;
  final String fullName;
  final String? email;
  final String? phone;
  final String? status;
}

class StaffPerformance {
  const StaffPerformance({
    required this.userId,
    required this.displayName,
    this.roles = const [],
    this.kycReviewed = 0,
    this.kycApproved = 0,
    this.kycAvgTurnaroundMinutes,
    this.membersReviewed = 0,
    this.shareRequestsDecided = 0,
    this.approvalsDecided = 0,
    this.enrollmentsDecided = 0,
    this.auditActions = 0,
    this.lastActiveAt,
  });

  factory StaffPerformance.fromJson(Map<String, dynamic> json) {
    return StaffPerformance(
      userId: json['user_id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      roles: (json['roles'] as List?)?.whereType<String>().toList() ?? const [],
      kycReviewed: (json['kyc_reviewed'] as num?)?.toInt() ?? 0,
      kycApproved: (json['kyc_approved'] as num?)?.toInt() ?? 0,
      kycAvgTurnaroundMinutes: (json['kyc_avg_turnaround_minutes'] as num?)
          ?.toDouble(),
      membersReviewed: (json['members_reviewed'] as num?)?.toInt() ?? 0,
      shareRequestsDecided:
          (json['share_requests_decided'] as num?)?.toInt() ?? 0,
      approvalsDecided: (json['approvals_decided'] as num?)?.toInt() ?? 0,
      enrollmentsDecided: (json['enrollments_decided'] as num?)?.toInt() ?? 0,
      auditActions: (json['audit_actions'] as num?)?.toInt() ?? 0,
      lastActiveAt: DateTime.tryParse(json['last_active_at'] as String? ?? ''),
    );
  }

  final String userId;
  final String displayName;
  final List<String> roles;
  final int kycReviewed;
  final int kycApproved;
  final double? kycAvgTurnaroundMinutes;
  final int membersReviewed;
  final int shareRequestsDecided;
  final int approvalsDecided;
  final int enrollmentsDecided;
  final int auditActions;
  final DateTime? lastActiveAt;
}

class AdminSetting {
  const AdminSetting({
    required this.key,
    required this.value,
    required this.description,
    this.updatedAt,
  });

  factory AdminSetting.fromJson(Map<String, dynamic> json) {
    return AdminSetting(
      key: json['key'] as String? ?? '',
      value: json['value'],
      description: json['description'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  final String key;
  final dynamic value;
  final String description;
  final DateTime? updatedAt;

  String get textValue => value?.toString() ?? '';

  List<String> get stringList {
    final raw = value;
    if (raw is List) return raw.whereType<String>().toList();
    return const [];
  }
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.entity,
    this.actor,
    this.createdAt,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    return AuditEntry(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      entity: json['entity'] as String? ?? '',
      actor: json['actor'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String action;
  final String entity;
  final String? actor;
  final DateTime? createdAt;
}

class ProfitDistribution {
  const ProfitDistribution({
    required this.id,
    required this.label,
    required this.totalProfit,
    required this.totalShares,
    required this.memberCount,
    required this.distributedAmount,
    this.note,
    this.createdAt,
  });
  factory ProfitDistribution.fromJson(Map<String, dynamic> json) =>
      ProfitDistribution(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? '',
        totalProfit: (json['total_profit'] ?? '0').toString(),
        totalShares: (json['total_shares'] as num?)?.toInt() ?? 0,
        memberCount: (json['member_count'] as num?)?.toInt() ?? 0,
        distributedAmount: (json['distributed_amount'] ?? '0').toString(),
        note: json['note'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
  final String id;
  final String label;
  final String totalProfit;
  final int totalShares;
  final int memberCount;
  final String distributedAmount;
  final String? note;
  final DateTime? createdAt;
}

class ProfitDistributionLine {
  const ProfitDistributionLine({
    required this.memberId,
    required this.fullName,
    required this.phone,
    required this.shares,
    required this.sharePercent,
    required this.profitAmount,
  });
  factory ProfitDistributionLine.fromJson(Map<String, dynamic> json) =>
      ProfitDistributionLine(
        memberId: json['member_id'] as String? ?? '',
        fullName: json['full_name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        shares: (json['shares'] as num?)?.toInt() ?? 0,
        sharePercent: (json['share_percent'] ?? '0').toString(),
        profitAmount: (json['profit_amount'] ?? '0').toString(),
      );
  final String memberId;
  final String fullName;
  final String phone;
  final int shares;
  final String sharePercent;
  final String profitAmount;
}

class ProfitDistributionReport {
  const ProfitDistributionReport({
    required this.distribution,
    required this.lines,
  });
  factory ProfitDistributionReport.fromJson(Map<String, dynamic> json) =>
      ProfitDistributionReport(
        distribution: ProfitDistribution.fromJson(
          (json['distribution'] as Map).cast<String, dynamic>(),
        ),
        lines: ((json['lines'] as List?) ?? const [])
            .map(
              (e) => ProfitDistributionLine.fromJson(
                (e as Map).cast<String, dynamic>(),
              ),
            )
            .toList(),
      );
  final ProfitDistribution distribution;
  final List<ProfitDistributionLine> lines;
}

class CashLedgerEntry {
  const CashLedgerEntry({
    required this.id,
    required this.direction,
    required this.category,
    required this.amount,
    this.memo,
    this.paymentRef,
    this.createdAt,
  });
  factory CashLedgerEntry.fromJson(Map<String, dynamic> json) =>
      CashLedgerEntry(
        id: (json['id'] ?? '').toString(),
        direction: json['direction'] as String? ?? '',
        category: json['category'] as String? ?? '',
        amount: (json['amount'] ?? '0').toString(),
        memo: json['memo'] as String?,
        paymentRef: json['payment_ref'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
  final String id;
  final String direction;
  final String category;
  final String amount;
  final String? memo;
  final String? paymentRef;
  final DateTime? createdAt;
}

class VerifiedMember {
  const VerifiedMember({
    required this.id,
    required this.memberNo,
    required this.fullName,
    this.phone,
    this.shares = 0,
  });

  factory VerifiedMember.fromJson(Map<String, dynamic> json) => VerifiedMember(
    id: (json['id'] ?? '').toString(),
    memberNo: (json['member_no'] ?? '').toString(),
    fullName: (json['full_name'] ?? '').toString(),
    phone: json['phone'] as String?,
    shares: (json['shares'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String memberNo;
  final String fullName;
  final String? phone;
  final int shares;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return fullName.toLowerCase().contains(q) ||
        memberNo.toLowerCase().contains(q) ||
        (phone?.contains(q) ?? false);
  }
}

class ExchangeQuote {
  const ExchangeQuote({
    required this.pricePerShare,
    required this.shares,
    required this.amount,
    required this.remainder,
    required this.pooledCash,
    required this.soldShares,
    required this.remainingShares,
  });

  factory ExchangeQuote.fromJson(Map<String, dynamic> json) => ExchangeQuote(
    pricePerShare: (json['price_per_share'] ?? '0.00').toString(),
    shares: (json['shares'] as num?)?.toInt() ?? 0,
    amount: (json['amount'] ?? '0.00').toString(),
    remainder: (json['remainder'] ?? '0.00').toString(),
    pooledCash: (json['pooled_cash'] ?? '0.00').toString(),
    soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
    remainingShares: (json['remaining_shares'] as num?)?.toInt() ?? 0,
  );

  final String pricePerShare;
  final int shares;
  final String amount;
  final String remainder;
  final String pooledCash;
  final int soldShares;
  final int remainingShares;
}

class ExchangeResult {
  const ExchangeResult({
    required this.shares,
    required this.amount,
    required this.pricePerShare,
    required this.version,
  });

  factory ExchangeResult.fromJson(Map<String, dynamic> json) => ExchangeResult(
    shares: (json['shares'] as num?)?.toInt() ?? 0,
    amount: (json['amount'] ?? '0.00').toString(),
    pricePerShare: (json['price_per_share'] ?? '0.00').toString(),
    version: (json['version'] as num?)?.toInt() ?? 0,
  );

  final int shares;
  final String amount;
  final String pricePerShare;
  final int version;
}

class ClearCashResult {
  const ClearCashResult({required this.cleared, this.cashLedgerId = ''});

  factory ClearCashResult.fromJson(Map<String, dynamic> json) =>
      ClearCashResult(
        cleared: (json['cleared'] ?? '0.00').toString(),
        cashLedgerId: (json['cash_ledger_id'] ?? '').toString(),
      );

  final String cleared;
  final String cashLedgerId;
}

class SharePriceEditResult {
  const SharePriceEditResult({
    required this.price,
    required this.previousPrice,
    required this.method,
    required this.netOtherAssets,
  });

  factory SharePriceEditResult.fromJson(Map<String, dynamic> json) =>
      SharePriceEditResult(
        price: (json['price'] ?? '0.00').toString(),
        previousPrice: (json['previous_price'] ?? '0.00').toString(),
        method: (json['method'] ?? '').toString(),
        netOtherAssets: (json['net_other_assets'] ?? '0.00').toString(),
      );

  final String price;
  final String previousPrice;
  final String method;
  final String netOtherAssets;
}

class ShareAmountValueResult {
  const ShareAmountValueResult({
    required this.authorizedShares,
    required this.totalValue,
    required this.price,
    required this.previousAuthorizedShares,
    required this.previousPrice,
    required this.previousTotalValue,
    required this.method,
    required this.netOtherAssets,
    required this.soldShares,
  });

  factory ShareAmountValueResult.fromJson(Map<String, dynamic> json) =>
      ShareAmountValueResult(
        authorizedShares: (json['authorized_shares'] as num?)?.toInt() ?? 0,
        totalValue: (json['total_value'] ?? '0.00').toString(),
        price: (json['price'] ?? '0.00').toString(),
        previousAuthorizedShares:
            (json['previous_authorized_shares'] as num?)?.toInt() ?? 0,
        previousPrice: (json['previous_price'] ?? '0.00').toString(),
        previousTotalValue: (json['previous_total_value'] ?? '0.00').toString(),
        method: (json['method'] ?? '').toString(),
        netOtherAssets: (json['net_other_assets'] ?? '0.00').toString(),
        soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
      );

  final int authorizedShares;
  final String totalValue;
  final String price;
  final int previousAuthorizedShares;
  final String previousPrice;
  final String previousTotalValue;
  final String method;
  final String netOtherAssets;
  final int soldShares;
}
