class KycSubmission {
  const KycSubmission({
    required this.id,
    required this.memberId,
    required this.status,
    this.submittedAt,
    this.decisionReason,
  });

  factory KycSubmission.fromJson(Map<String, dynamic> json) {
    return KycSubmission(
      id: json['id'] as String? ?? json['submission_id'] as String? ?? '',
      memberId: json['member_id'] as String? ?? '',
      status: json['status'] as String? ?? 'draft',
      submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? ''),
      decisionReason: json['decision_reason'] as String?,
    );
  }

  final String id;
  final String memberId;
  final String status;
  final DateTime? submittedAt;
  final String? decisionReason;
}

class KycDocument {
  const KycDocument({
    required this.id,
    required this.docType,
    required this.storagePath,
    required this.status,
    this.rejectReason,
    this.livenessMeta = const {},
  });

  factory KycDocument.fromJson(Map<String, dynamic> json) {
    return KycDocument(
      id: json['id'] as String? ?? '',
      docType: json['doc_type'] as String? ?? '',
      storagePath: json['storage_path'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      rejectReason: json['reject_reason'] as String?,
      livenessMeta:
          (json['liveness_meta'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }

  final String id;
  final String docType;
  final String storagePath;
  final String status;
  final String? rejectReason;
  final Map<String, dynamic> livenessMeta;
}
