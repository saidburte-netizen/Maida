import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_repository.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_request.dart';

class SupabaseAccountDeletionRepository implements AccountDeletionRepository {
  SupabaseAccountDeletionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<AccountDeletionRequest> requestDeletion() async {
    final response = await _client.rpc<dynamic>('request_account_deletion');
    return _request(response);
  }

  @override
  Future<List<AccountDeletionRequest>> listMyRequests() async {
    final response = await _client.rpc<dynamic>(
      'list_my_account_deletion_requests',
    );
    return _requests(response);
  }

  @override
  Future<List<AccountDeletionRequest>> listStaffRequests() async {
    final response = await _client.rpc<dynamic>(
      'list_account_deletion_requests',
    );
    return _requests(response);
  }

  @override
  Future<void> reviewRequest({
    required String requestId,
    required String decision,
  }) async {
    await _client.rpc<dynamic>(
      'review_account_deletion_request',
      params: {'p_request_id': requestId, 'p_decision': decision},
    );
  }

  static AccountDeletionRequest _request(Object? response) {
    if (response is Map) {
      return AccountDeletionRequest.fromJson(response.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }

  static List<AccountDeletionRequest> _requests(Object? response) {
    if (response is Map && response['items'] is List) {
      return (response['items'] as List)
          .whereType<Map>()
          .map(
            (item) =>
                AccountDeletionRequest.fromJson(item.cast<String, dynamic>()),
          )
          .toList();
    }
    throw const ServerFailure();
  }
}
