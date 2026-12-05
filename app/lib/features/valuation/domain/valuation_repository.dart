import 'valuation_models.dart';

abstract class ValuationRepository {
  Future<ValuationMetrics?> metrics();

  Future<List<AnnualResult>> annualResults();

  Future<AnnualResultSubmission> recordAnnualResults({
    required int fiscalYear,
    required String auditedNetProfit,
    required String totalAssets,
    required String totalLiabilities,
    required String memberSavings,
    required int totalSharesAtYearEnd,
    required String auditReportRef,
    required String idempotencyKey,
  });

  Future<AnnualResultApproval> approveAnnualResults(String annualResultId);
}
