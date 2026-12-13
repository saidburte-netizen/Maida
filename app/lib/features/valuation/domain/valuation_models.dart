import 'package:decimal/decimal.dart';

class AnnualResult {
  const AnnualResult({
    required this.id,
    required this.fiscalYear,
    required this.fiscalYearEndDate,
    required this.auditedNetProfit,
    required this.totalAssets,
    required this.totalLiabilities,
    required this.memberSavings,
    required this.totalSharesAtYearEnd,
    required this.soldSharesAtYearEnd,
    required this.auditReportRef,
    required this.status,
    required this.shareBasis,
    required this.createdBy,
    this.approvedBy,
    this.approvedAt,
    this.approvalId,
    this.approvalStatus,
    this.approvalRequestedBy,
    this.createdAt,
  });

  factory AnnualResult.fromJson(Map<String, dynamic> json) {
    return AnnualResult(
      id: json['id'] as String,
      fiscalYear: _int(json['fiscal_year']),
      fiscalYearEndDate: json['fiscal_year_end_date'] as String? ?? 'Sene 30',
      auditedNetProfit: _money(json['audited_net_profit']),
      totalAssets: _money(json['total_assets']),
      totalLiabilities: _money(json['total_liabilities']),
      memberSavings: _money(json['member_savings']),
      totalSharesAtYearEnd: _int(json['total_shares_at_year_end']),
      soldSharesAtYearEnd: _int(json['sold_shares_at_year_end']),
      auditReportRef: json['audit_report_ref'] as String? ?? '',
      status: json['status'] as String? ?? 'draft',
      shareBasis: json['share_basis'] as String? ?? 'authorized',
      createdBy: json['created_by'] as String? ?? '',
      approvedBy: json['approved_by'] as String?,
      approvedAt: DateTime.tryParse(json['approved_at'] as String? ?? ''),
      approvalId: json['approval_id'] as String?,
      approvalStatus: json['approval_status'] as String?,
      approvalRequestedBy: json['approval_requested_by'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final int fiscalYear;
  final String fiscalYearEndDate;
  final String auditedNetProfit;
  final String totalAssets;
  final String totalLiabilities;
  final String memberSavings;
  final int totalSharesAtYearEnd;
  final int soldSharesAtYearEnd;
  final String auditReportRef;
  final String status;
  final String shareBasis;
  final String createdBy;
  final String? approvedBy;
  final DateTime? approvedAt;
  final String? approvalId;
  final String? approvalStatus;
  final String? approvalRequestedBy;
  final DateTime? createdAt;

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'draft' || status == 'pending_approval';

  int get valuationShares =>
      shareBasis == 'sold' ? soldSharesAtYearEnd : totalSharesAtYearEnd;

  Decimal get netAssets =>
      Decimal.parse(totalAssets) - Decimal.parse(totalLiabilities);

  String? get vps {
    final shares = valuationShares;
    if (shares <= 0) return null;
    return (double.parse(netAssets.toString()) / shares).toStringAsFixed(2);
  }

  String? get eps {
    final shares = valuationShares;
    if (shares <= 0) return null;
    return (double.parse(auditedNetProfit) / shares).toStringAsFixed(2);
  }

  static String _money(Object? value) {
    if (value == null) return '0.00';
    if (value is num) return value.toStringAsFixed(2);
    return value.toString();
  }

  static int _int(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class AnnualResultSubmission {
  const AnnualResultSubmission({
    required this.id,
    required this.fiscalYear,
    required this.status,
    required this.auditReportRef,
    required this.approvalId,
    required this.replayed,
  });

  factory AnnualResultSubmission.fromJson(Map<String, dynamic> json) {
    return AnnualResultSubmission(
      id: json['id'] as String,
      fiscalYear: _int(json['fiscal_year']),
      status: json['status'] as String? ?? 'draft',
      auditReportRef: json['audit_report_ref'] as String? ?? '',
      approvalId: json['approval_id'] as String? ?? '',
      replayed: json['replayed'] as bool? ?? false,
    );
  }

  final String id;
  final int fiscalYear;
  final String status;
  final String auditReportRef;
  final String approvalId;
  final bool replayed;

  static int _int(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class AnnualResultApproval {
  const AnnualResultApproval({
    required this.id,
    required this.status,
    required this.fiscalYear,
    required this.valuationApplied,
    required this.currentShareValue,
    required this.offerPrice,
    required this.notified,
    this.vps,
    this.shareBasis,
    this.replayed = false,
  });

  factory AnnualResultApproval.fromJson(Map<String, dynamic> json) {
    return AnnualResultApproval(
      id: json['id'] as String,
      status: json['status'] as String? ?? 'approved',
      fiscalYear: _int(json['fiscal_year']),
      valuationApplied: json['valuation_applied'] as bool? ?? false,
      currentShareValue: json['current_share_value'] as String? ?? '0.00',
      offerPrice: json['offer_price'] as String? ?? '0.00',
      notified: _int(json['notified']),
      vps: json['vps'] as String?,
      shareBasis: json['share_basis'] as String?,
      replayed: json['replayed'] as bool? ?? false,
    );
  }

  final String id;
  final String status;
  final int fiscalYear;
  final bool valuationApplied;
  final String currentShareValue;
  final String offerPrice;
  final int notified;
  final String? vps;
  final String? shareBasis;
  final bool replayed;

  static int _int(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class ValuationMetrics {
  const ValuationMetrics({
    required this.fiscalYear,
    required this.fiscalYearEndDate,
    required this.netAssets,
    required this.shareBasis,
    required this.asOf,
    required this.source,
    this.eps,
    this.vps,
  });

  factory ValuationMetrics.fromJson(Map<String, dynamic> json) {
    return ValuationMetrics(
      fiscalYear: (json['fiscal_year'] as num?)?.toInt() ?? 0,
      fiscalYearEndDate: json['fiscal_year_end_date'] as String? ?? 'Sene 30',
      netAssets: json['net_assets'] as String? ?? '0.00',
      shareBasis: json['share_basis'] as String? ?? 'authorized',
      asOf: DateTime.parse(json['as_of'] as String),
      source: json['source'] as String? ?? 'audited',
      eps: json['eps'] as String?,
      vps: json['vps'] as String?,
    );
  }

  final int fiscalYear;
  final String fiscalYearEndDate;
  final String netAssets;
  final String shareBasis;
  final DateTime asOf;
  final String source;
  final String? eps;
  final String? vps;
}
