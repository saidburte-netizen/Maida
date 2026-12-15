import 'package:decimal/decimal.dart';

import 'package:maida_sacco/core/utils/money.dart';

class SharePricing {
  const SharePricing({
    required this.pooledCash,
    required this.netOtherAssets,
    required this.soldShares,
    required this.authorizedShares,
    required this.availableShares,
    required this.offerPrice,
    required this.computedPrice,
    required this.priceBasis,
    required this.asOf,
    this.lastPublishedAt,
    this.nextUpdateAt,
    this.priceUpdateHours = 24,
    this.livePreviewPrice,
    this.livePreviewBasis,
    this.liveMode = false,
  });

  factory SharePricing.fromJson(Map<String, dynamic> json) {
    return SharePricing(
      pooledCash: json['pooled_cash'] as String? ?? '0.00',
      netOtherAssets: json['net_other_assets'] as String? ?? '0.00',
      soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
      authorizedShares: (json['authorized_shares'] as num?)?.toInt() ?? 0,
      availableShares: (json['available_shares'] as num?)?.toInt() ?? 0,
      offerPrice: json['offer_price'] as String? ?? '0.00',
      computedPrice: json['computed_price'] as String? ?? '0.00',
      priceBasis: json['price_basis'] as String? ?? 'offer',
      asOf:
          DateTime.tryParse(json['as_of'] as String? ?? '') ??
          DateTime.now().toUtc(),
      lastPublishedAt: DateTime.tryParse(
        json['last_published_at'] as String? ?? '',
      ),
      nextUpdateAt: DateTime.tryParse(json['next_update_at'] as String? ?? ''),
      priceUpdateHours: (json['price_update_hours'] as num?)?.toInt() ?? 24,
      livePreviewPrice: json['live_preview_price'] as String?,
      livePreviewBasis: json['live_preview_basis'] as String?,
      liveMode: json['live_mode'] as bool? ?? false,
    );
  }

  final String pooledCash;
  final String netOtherAssets;
  final int soldShares;
  final int authorizedShares;
  final int availableShares;
  final String offerPrice;
  final String computedPrice;
  final String priceBasis; // 'offer' | 'computed'
  final DateTime asOf;
  final DateTime? lastPublishedAt;
  final DateTime? nextUpdateAt;
  final int priceUpdateHours;
  final String? livePreviewPrice;
  final String? livePreviewBasis;
  final bool liveMode;

  String get displayPrice => computedPrice;
}

class PriceChange {
  const PriceChange({required this.current, required this.previous});

  final String current;
  final String previous;

  Decimal get _currentAmount => Money.parse(current);
  Decimal get _previousAmount => Money.parse(previous);
  Decimal get amount => _currentAmount - _previousAmount;
  double get percent {
    final previous = _previousAmount.toDouble();
    if (previous == 0) return 0;
    return (_currentAmount.toDouble() - previous) / previous * 100;
  }

  bool get isUp => amount > Decimal.zero;
  bool get isDown => amount < Decimal.zero;
  bool get isUnchanged => amount == Decimal.zero;

  String get arrow => isUp
      ? '↑'
      : isDown
      ? '↓'
      : '→';
  String get amountLabel => Money.formatEtb(amount.abs().toStringAsFixed(2));
  String get percentLabel =>
      '${isUp
          ? '+'
          : isDown
          ? '-'
          : ''}${percent.abs().toStringAsFixed(1)}%';
  String get label => '$arrow $amountLabel ($percentLabel)';
}
