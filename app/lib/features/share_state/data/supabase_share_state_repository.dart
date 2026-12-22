import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/domain/share_state_repository.dart';

class SupabaseShareStateRepository implements ShareStateRepository {
  SupabaseShareStateRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ShareState> getShareState() async {
    final res = await _client.rpc<dynamic>('get_share_state');
    final map = (res as Map).cast<String, dynamic>();
    return ShareState.fromJson(map);
  }

  @override
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  }) async {
    final res = await _client.rpc<dynamic>(
      'get_share_history',
      params: {'p_limit': limit, 'p_before_version': beforeVersion},
    );
    final list = (res as List).cast<dynamic>();
    return list
        .map((e) => ShareState.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  @override
  Stream<ShareState> watchShareState() {
    return _client
        .from('share_state')
        .stream(primaryKey: ['id'])
        .eq('id', 1)
        .asyncMap((_) => getShareState());
  }

  @override
  Future<SharePricing> getSharePricing() async {
    final res = await _client.rpc<dynamic>('get_share_pricing');
    final map = (res as Map).cast<String, dynamic>();
    return SharePricing.fromJson(map);
  }

  @override
  Future<List<SharePricePoint>> listSharePriceHistory({
    required int limit,
  }) async {
    final res = await _client.rpc<dynamic>(
      'list_share_price_history',
      params: {'p_limit': limit},
    );
    final list = (res as List?) ?? const <dynamic>[];
    return list
        .map(
          (e) => SharePricePoint.fromJson((e as Map).cast<String, dynamic>()),
        )
        .toList();
  }

  @override
  Future<ShareReport> getShareReport({int days = 30}) async {
    final res = await _client.rpc<dynamic>(
      'get_share_report',
      params: {'p_days': days},
    );
    final map = (res as Map).cast<String, dynamic>();
    return ShareReport.fromJson(map);
  }
}
