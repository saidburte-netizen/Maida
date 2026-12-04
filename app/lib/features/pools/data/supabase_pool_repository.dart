import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/pools/domain/pool_models.dart';
import 'package:maida_sacco/features/pools/domain/pool_repository.dart';

class SupabasePoolRepository implements PoolRepository {
  SupabasePoolRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<PoolOverview> overview() async {
    final response = await _client.rpc<dynamic>('get_pool_overview');
    if (response is Map) {
      return PoolOverview.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }

  @override
  Future<List<PoolPolicy>> policies() async {
    final response = await _client.rpc<dynamic>('list_pool_policies');
    if (response is List) {
      return response
          .whereType<Map>()
          .map((item) => PoolPolicy.fromJson(item.cast<String, dynamic>()))
          .toList();
    }
    throw const ServerFailure();
  }

  @override
  Future<int> proposePolicy({
    required Map<String, double> allocations,
    required double minReservePct,
    String? note,
  }) async {
    final response = await _client.rpc<dynamic>(
      'propose_pool_policy',
      params: {
        'p_allocations': allocations,
        'p_min_reserve_pct': minReservePct,
        'p_note': note,
      },
    );
    if (response is Map) return (response['version'] as num?)?.toInt() ?? 0;
    throw const ServerFailure();
  }

  @override
  Future<void> decidePolicy({
    required int version,
    required String decision,
    String? note,
  }) async {
    await _client.rpc<dynamic>(
      'decide_pool_policy',
      params: {
        'p_version': version,
        'p_decision': decision,
        'p_note': note,
      },
    );
  }

  @override
  Future<void> allocate({
    required String poolCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'allocate_to_pool',
      params: {
        'p_pool_code': poolCode,
        'p_amount': amount,
        'p_memo': memo,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<DisburseCheck> canDisburse({
    required String poolCode,
    required String amount,
  }) async {
    final response = await _client.rpc<dynamic>(
      'can_disburse',
      params: {'p_pool_code': poolCode, 'p_amount': amount},
    );
    if (response is Map) {
      return DisburseCheck.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }

  @override
  Future<void> disburse({
    required String poolCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'record_pool_disbursement',
      params: {
        'p_pool_code': poolCode,
        'p_amount': amount,
        'p_memo': memo,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<void> transfer({
    required String fromCode,
    required String toCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'transfer_between_pools',
      params: {
        'p_from_code': fromCode,
        'p_to_code': toCode,
        'p_amount': amount,
        'p_memo': memo,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<List<PoolBalanceProblem>> checkBalances() async {
    final response = await _client.rpc<dynamic>('check_pool_balances');
    if (response is List) {
      return response
          .whereType<Map>()
          .map((item) =>
              PoolBalanceProblem.fromJson(item.cast<String, dynamic>()))
          .toList();
    }
    if (response is Map) {
      return [PoolBalanceProblem.fromJson(response.cast<String, dynamic>())];
    }
    return const [];
  }
}
