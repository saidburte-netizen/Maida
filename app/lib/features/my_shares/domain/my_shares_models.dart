enum PurchaseRequestStatus {
  pending,
  confirmed,
  rejected,
  cancelled,
  expired,
  unknown,
}

class MemberHolding {
  const MemberHolding({required this.shares});

  factory MemberHolding.fromJson(Map<String, dynamic> json) {
    return MemberHolding(shares: (json['shares'] as num?)?.toInt() ?? 0);
  }

  final int shares;
}

class SharePurchaseRequest {
  const SharePurchaseRequest({
    required this.id,
    required this.shares,
    required this.status,
    this.createdAt,
  });

  factory SharePurchaseRequest.fromJson(Map<String, dynamic> json) {
    return SharePurchaseRequest(
      id: json['id'] as String? ?? '',
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      status: requestStatusFromString(json['status'] as String?),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final int shares;
  final PurchaseRequestStatus status;
  final DateTime? createdAt;
}

class MemberTransaction {
  const MemberTransaction({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.shares,
    this.amount,
    this.memo,
    this.paymentRef,
  });

  factory MemberTransaction.fromJson(Map<String, dynamic> json) {
    final payload = (json['payload'] as Map?)?.cast<String, dynamic>() ?? json;
    return MemberTransaction(
      id: json['id'] as String? ?? payload['id'] as String? ?? '',
      kind: json['kind'] as String? ?? 'share',
      createdAt: DateTime.tryParse(
        (json['created_at'] ?? payload['created_at']) as String? ?? '',
      ),
      shares: (payload['shares'] as num?)?.toInt(),
      amount: payload['amount']?.toString(),
      memo: payload['memo'] as String?,
      paymentRef: payload['payment_ref'] as String?,
    );
  }

  final String id;
  final String kind;
  final DateTime? createdAt;
  final int? shares;
  final String? amount;
  final String? memo;
  final String? paymentRef;
}

PurchaseRequestStatus requestStatusFromString(String? value) {
  return switch (value) {
    'pending' => PurchaseRequestStatus.pending,
    'confirmed' => PurchaseRequestStatus.confirmed,
    'rejected' => PurchaseRequestStatus.rejected,
    'cancelled' => PurchaseRequestStatus.cancelled,
    'expired' => PurchaseRequestStatus.expired,
    _ => PurchaseRequestStatus.unknown,
  };
}
