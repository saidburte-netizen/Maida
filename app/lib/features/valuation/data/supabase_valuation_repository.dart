import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_models.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_repository.dart';

class SupabaseValuationRepository implements ValuationRepository {
  SupabaseValuationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ValuationMetrics?> metrics() async {
    final response = await _client.rpc<dynamic>('get_valuation_metrics');
    if (response == null) return null;
    if (response is Map) {
      return ValuationMetrics.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }

  @override
  Future<List<AnnualResult>> annualResults() async {
    final response = await _client.rpc<dynamic>('list_annual_results');
    if (response is List) {
      return response
          .whereType<Map>()
          .map((item) => AnnualResult.fromJson(item.cast<String, dynamic>()))
          .toList();
    }
    throw const ServerFailure();
  }

  @override
  Future<AnnualResultSubmission> recordAnnualResults({
    required int fiscalYear,
    required String auditedNetProfit,
    required String totalAssets,
    required String totalLiabilities,
    required String memberSavings,
    required int totalSharesAtYearEnd,
    required String auditReportRef,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'record_annual_results',
      params: {
        'p_fiscal_year': fiscalYear,
        'p_audited_net_profit': auditedNetProfit,
        'p_total_assets': totalAssets,
        'p_total_liabilities': totalLiabilities,
        'p_member_savings': memberSavings,
        'p_total_shares_at_year_end': totalSharesAtYearEnd,
        'p_audit_report_ref': auditReportRef,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map) {
      return AnnualResultSubmission.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }

  @override
  Future<AnnualResultApproval> approveAnnualResults(
    String annualResultId,
  ) async {
    final response = await _client.rpc<dynamic>(
      'approve_annual_results',
      params: {'p_annual_results_id': annualResultId},
    );
    if (response is Map) {
      return AnnualResultApproval.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }
}
