import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_repository.dart';

class SupabaseMySharesRepository implements MySharesRepository {
  SupabaseMySharesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<MemberHolding> getHoldings() async {
    final response = await _client.rpc<dynamic>('get_my_holdings');
    return MemberHolding.fromJson(_asMap(response));
  }

  @override
  Future<SharePurchaseRequest> requestPurchase({
    required int shares,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'request_share_purchase',
      params: {'p_shares': shares, 'p_idempotency_key': idempotencyKey},
    );
    return SharePurchaseRequest.fromJson(_asMap(response));
  }

  @override
  Future<List<SharePurchaseRequest>> listRequests() async {
    final response = await _client.rpc<dynamic>('list_my_requests');
    return _asList(response).map(SharePurchaseRequest.fromJson).toList();
  }

  @override
  Future<List<MemberTransaction>> listTransactions({
    required int limit,
    String? beforeId,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_my_transactions',
      params: {'p_limit': limit, 'p_before_id': beforeId},
    );
    return _asList(response).map(MemberTransaction.fromJson).toList();
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.cast<String, dynamic>();
    throw const ServerFailure();
  }

  static List<Map<String, dynamic>> _asList(Object? value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return const [];
  }
}
