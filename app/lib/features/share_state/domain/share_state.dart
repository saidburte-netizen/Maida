class ShareState {
  const ShareState({
    required this.version,
    required this.asOf,
    required this.currency,
    required this.authorizedShares,
    required this.soldShares,
    required this.remainingShares,
    required this.offerPrice,
    required this.soldValue,
    required this.remainingValue,
    required this.pooledCash,
    required this.currentShareValue,
    required this.policyCode,
    required this.policyVersion,
  });

  factory ShareState.fromJson(Map<String, dynamic> json) {
    final policy = (json['policy'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ShareState(
      version: (json['version'] as num).toInt(),
      asOf: DateTime.parse(json['as_of'] as String),
      currency: json['currency'] as String? ?? 'ETB',
      authorizedShares: (json['authorized_shares'] as num).toInt(),
      soldShares: (json['sold_shares'] as num).toInt(),
      remainingShares: (json['remaining_shares'] as num).toInt(),
      offerPrice: json['offer_price'] as String,
      soldValue: json['sold_value'] as String,
      remainingValue: json['remaining_value'] as String,
      pooledCash: json['pooled_cash'] as String,
      currentShareValue: json['current_share_value'] as String,
      policyCode: policy['code'] as String? ?? 'nav_v1',
      policyVersion: (policy['version'] as num?)?.toInt() ?? 1,
    );
  }

  final int version;
  final DateTime asOf;
  final String currency;
  final int authorizedShares;
  final int soldShares;
  final int remainingShares;
  final String offerPrice;
  final String soldValue;
  final String remainingValue;
  final String pooledCash;
  final String currentShareValue;
  final String policyCode;
  final int policyVersion;

  Map<String, dynamic> toJson() => {
        'version': version,
        'as_of': asOf.toUtc().toIso8601String(),
        'currency': currency,
        'authorized_shares': authorizedShares,
        'sold_shares': soldShares,
        'remaining_shares': remainingShares,
        'offer_price': offerPrice,
        'sold_value': soldValue,
        'remaining_value': remainingValue,
        'pooled_cash': pooledCash,
        'current_share_value': currentShareValue,
        'policy': {'code': policyCode, 'version': policyVersion},
      };
}
