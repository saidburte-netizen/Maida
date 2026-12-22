class ShareReportSummary {
  const ShareReportSummary({
    required this.price,
    required this.soldShares,
    required this.remainingShares,
    required this.pooledCash,
    required this.netOtherAssets,
    required this.holders,
    required this.totalIssued,
    required this.totalRedeemed,
  });

  factory ShareReportSummary.fromJson(Map<String, dynamic> json) {
    return ShareReportSummary(
      price: (json['price'] ?? '0.00').toString(),
      soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
      remainingShares: (json['remaining_shares'] as num?)?.toInt() ?? 0,
      pooledCash: (json['pooled_cash'] ?? '0.00').toString(),
      netOtherAssets: (json['net_other_assets'] ?? '0.00').toString(),
      holders: (json['holders'] as num?)?.toInt() ?? 0,
      totalIssued: (json['total_issued'] as num?)?.toInt() ?? 0,
      totalRedeemed: (json['total_redeemed'] as num?)?.toInt() ?? 0,
    );
  }

  final String price;
  final int soldShares;
  final int remainingShares;
  final String pooledCash;
  final String netOtherAssets;
  final int holders;
  final int totalIssued;
  final int totalRedeemed;
}

class ShareReportPoint {
  const ShareReportPoint({
    required this.day,
    required this.price,
    required this.pooledCash,
    required this.soldShares,
    required this.issued,
    required this.redeemed,
  });

  factory ShareReportPoint.fromJson(Map<String, dynamic> json) {
    return ShareReportPoint(
      day: DateTime.tryParse((json['day'] ?? '').toString()) ?? DateTime.now(),
      price: (json['price'] ?? '0.00').toString(),
      pooledCash: (json['pooled_cash'] ?? '0.00').toString(),
      soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
      issued: (json['issued'] as num?)?.toInt() ?? 0,
      redeemed: (json['redeemed'] as num?)?.toInt() ?? 0,
    );
  }

  final DateTime day;
  final String price;
  final String pooledCash;
  final int soldShares;
  final int issued;
  final int redeemed;
}

class ShareReport {
  const ShareReport({required this.summary, required this.series});

  factory ShareReport.fromJson(Map<String, dynamic> json) {
    final summaryJson = json['summary'];
    final seriesJson = json['series'];
    return ShareReport(
      summary: ShareReportSummary.fromJson(
        summaryJson is Map
            ? summaryJson.cast<String, dynamic>()
            : const <String, dynamic>{},
      ),
      series: seriesJson is List
          ? seriesJson
                .whereType<Map>()
                .map(
                  (item) =>
                      ShareReportPoint.fromJson(item.cast<String, dynamic>()),
                )
                .toList()
          : const <ShareReportPoint>[],
    );
  }

  final ShareReportSummary summary;
  final List<ShareReportPoint> series;

  bool get hasChartData => series.isNotEmpty;
}
