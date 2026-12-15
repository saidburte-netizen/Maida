class SharePricePoint {
  const SharePricePoint({
    required this.price,
    required this.basis,
    required this.pooledCash,
    required this.soldShares,
    required this.at,
    this.reason,
  });

  factory SharePricePoint.fromJson(Map<String, dynamic> json) {
    return SharePricePoint(
      price: json['price'] as String? ?? '0.00',
      basis: json['basis'] as String? ?? 'offer',
      pooledCash: json['pooled_cash'] as String? ?? '0.00',
      soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
      at:
          DateTime.tryParse(json['at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      reason: json['reason'] as String?,
    );
  }

  final String price;
  final String basis;
  final String pooledCash;
  final int soldShares;
  final DateTime at;
  final String? reason;
}
