const kycIdentityTypes = ['national_id', 'kebele_id', 'passport'];

const kycDocumentTypes = [
  'national_id',
  'kebele_id',
  'passport',
  'driving_license',
  'selfie',
  'proof_of_address',
  'other',
];

class KycDocument {
  const KycDocument({
    required this.id,
    required this.docType,
    required this.status,
    this.rejectionReason,
    this.createdAt,
    this.reviewedAt,
  });

  factory KycDocument.fromJson(Map<String, dynamic> json) {
    return KycDocument(
      id: json['id'] as String? ?? json['document_id'] as String? ?? '',
      docType: json['doc_type'] as String? ?? 'other',
      status: json['status'] as String? ?? 'pending',
      rejectionReason: json['rejection_reason'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      reviewedAt: DateTime.tryParse(json['reviewed_at'] as String? ?? ''),
    );
  }

  final String id;
  final String docType;
  final String status;
  final String? rejectionReason;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}

class KycQueueItem {
  const KycQueueItem({
    required this.documentId,
    required this.memberId,
    required this.memberNo,
    required this.fullName,
    required this.docType,
    required this.status,
    required this.storagePath,
    this.phone,
    this.createdAt,
  });

  factory KycQueueItem.fromJson(Map<String, dynamic> json) {
    return KycQueueItem(
      documentId: json['document_id'] as String? ?? '',
      memberId: json['member_id'] as String? ?? '',
      memberNo: json['member_no'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      docType: json['doc_type'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      storagePath: json['storage_path'] as String? ?? '',
      phone: json['phone'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String documentId;
  final String memberId;
  final String memberNo;
  final String fullName;
  final String docType;
  final String status;
  final String storagePath;
  final String? phone;
  final DateTime? createdAt;
}
