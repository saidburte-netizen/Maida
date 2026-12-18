class MyKycStatus {
  const MyKycStatus({required this.memberStatus, required this.submission});

  factory MyKycStatus.fromJson(Map<String, dynamic> json) {
    final submission = json['submission'];
    return MyKycStatus(
      memberStatus: json['member_status'] as String? ?? 'draft',
      submission: submission is Map
          ? KycSubmissionStatus.fromRpcJson(
              Map<String, dynamic>.from(submission),
              documents: json['documents'],
            )
          : null,
    );
  }

  final String memberStatus;
  final KycSubmissionStatus? submission;
}

class KycSubmissionStatus {
  const KycSubmissionStatus({
    required this.id,
    required this.status,
    required this.documents,
    this.submittedAt,
    this.decidedAt,
    this.decisionReason,
  });

  factory KycSubmissionStatus.fromRpcJson(
    Map<String, dynamic> json, {
    Object? documents,
  }) {
    final docs = documents ?? json['kyc_documents'];
    return KycSubmissionStatus(
      id: json['id'] as String,
      status: json['status'] as String,
      submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? ''),
      decidedAt: DateTime.tryParse(json['decided_at'] as String? ?? ''),
      decisionReason: json['decision_reason'] as String?,
      documents: docs is List
          ? docs
                .whereType<Map>()
                .map(
                  (document) => KycDocumentReviewStatus.fromJson(
                    Map<String, dynamic>.from(document),
                  ),
                )
                .toList()
          : const [],
    );
  }

  factory KycSubmissionStatus.fromJson(Map<String, dynamic> json) {
    return KycSubmissionStatus.fromRpcJson(json);
  }

  final String id;
  final String status;
  final DateTime? submittedAt;
  final DateTime? decidedAt;
  final String? decisionReason;
  final List<KycDocumentReviewStatus> documents;

  List<KycDocumentReviewStatus> get latestDocuments {
    final latest = <String, KycDocumentReviewStatus>{};
    for (final document in documents) {
      final previous = latest[document.type];
      if (previous == null ||
          (document.createdAt != null &&
              (previous.createdAt == null ||
                  document.createdAt!.isAfter(previous.createdAt!)))) {
        latest[document.type] = document;
      }
    }
    return latest.values.toList();
  }
}

class KycDocumentReviewStatus {
  const KycDocumentReviewStatus({
    required this.type,
    required this.status,
    this.rejectReason,
    this.createdAt,
  });

  factory KycDocumentReviewStatus.fromJson(Map<String, dynamic> json) {
    return KycDocumentReviewStatus(
      type: json['doc_type'] as String,
      status: json['status'] as String,
      rejectReason: json['reject_reason'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String type;
  final String status;
  final String? rejectReason;
  final DateTime? createdAt;
}
