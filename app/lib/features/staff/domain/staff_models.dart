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
