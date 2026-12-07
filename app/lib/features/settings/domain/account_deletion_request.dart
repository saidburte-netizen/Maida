enum AccountDeletionStatus { pending, processing, completed, rejected, unknown }

class AccountDeletionRequest {
  const AccountDeletionRequest({
    required this.id,
    required this.status,
    this.memberNo,
    this.requestedAt,
    this.handledAt,
  });

  final String id;
  final AccountDeletionStatus status;
  final String? memberNo;
  final DateTime? requestedAt;
  final DateTime? handledAt;

  factory AccountDeletionRequest.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Deletion request ID is missing');
    }

    return AccountDeletionRequest(
      id: id,
      status: switch (json['status']) {
        'pending' => AccountDeletionStatus.pending,
        'processing' => AccountDeletionStatus.processing,
        'completed' => AccountDeletionStatus.completed,
        'rejected' => AccountDeletionStatus.rejected,
        _ => AccountDeletionStatus.unknown,
      },
      memberNo: json['member_no'] as String?,
      requestedAt: DateTime.tryParse(json['requested_at'] as String? ?? ''),
      handledAt: DateTime.tryParse(json['handled_at'] as String? ?? ''),
    );
  }
}
