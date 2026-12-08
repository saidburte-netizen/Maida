class PendingPurchaseRequest {
  const PendingPurchaseRequest({
    required this.id,
    required this.shares,
    this.memberId,
    this.memberNo,
    this.fullName,
    this.createdAt,
  });

  factory PendingPurchaseRequest.fromJson(Map<String, dynamic> json) {
    return PendingPurchaseRequest(
      id: json['id'] as String? ?? '',
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      memberId: json['member_id'] as String?,
      memberNo: json['member_no'] as String?,
      fullName: json['full_name'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final int shares;
  final String? memberId;
  final String? memberNo;
  final String? fullName;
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
