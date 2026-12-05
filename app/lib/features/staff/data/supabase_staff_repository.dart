import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

class SupabaseStaffRepository implements StaffRepository {
  SupabaseStaffRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PendingPurchaseRequest>> listPendingRequests() async {
    return _list(
      await _client.rpc<dynamic>('list_pending_requests'),
      PendingPurchaseRequest.fromJson,
    );
  }

  @override
  Future<void> confirmPurchase({
    required String requestId,
    required String cashReceived,
    required String paymentRef,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'confirm_share_purchase',
      params: {
        'p_request_id': requestId,
        'p_cash_received': cashReceived,
        'p_payment_ref': paymentRef,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<void> rejectPurchase({
    required String requestId,
    required String reason,
  }) async {
    await _client.rpc<dynamic>(
      'reject_share_request',
      params: {'p_request_id': requestId, 'p_reason': reason},
    );
  }

  @override
  Future<void> postCashEntry({
    required String category,
    required String direction,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'post_cash_entry',
      params: {
        'p_category': category,
        'p_direction': direction,
        'p_amount': amount,
        'p_memo': memo,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<void> redeemShares({
    required String memberId,
    required int shares,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'redeem_shares',
      params: {
        'p_member_id': memberId,
        'p_shares': shares,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<List<StaffApproval>> listApprovals() async {
    return _list(
      await _client.rpc<dynamic>('list_approvals'),
      StaffApproval.fromJson,
    );
  }

  @override
  Future<void> approvePending(String approvalId) async {
    await _client.rpc<dynamic>(
      'approve_pending',
      params: {'p_approval_id': approvalId},
    );
  }

  @override
  Future<void> rejectPending({
    required String approvalId,
    required String reason,
  }) async {
    await _client.rpc<dynamic>(
      'reject_pending',
      params: {'p_approval_id': approvalId, 'p_reason': reason},
    );
  }

  @override
  Future<void> setOfferPrice({
    required String newPrice,
    required String reason,
  }) async {
    await _client.rpc<dynamic>(
      'set_offer_price',
      params: {'p_new_price': newPrice, 'p_reason': reason},
    );
  }

  @override
  Future<void> increaseAuthorizedShares({
    required int additional,
    required String reason,
  }) async {
    await _client.rpc<dynamic>(
      'increase_authorized_shares',
      params: {'p_additional': additional, 'p_reason': reason},
    );
  }

  @override
  Future<void> reviewMember({
    required String memberId,
    required String decision,
    required String note,
  }) async {
    await _client.rpc<dynamic>(
      'review_member',
      params: {'p_member_id': memberId, 'p_decision': decision, 'p_note': note},
    );
  }

  @override
  Future<List<MemberQueueItem>> listMemberQueue() async {
    return _list(
      await _client.rpc<dynamic>('list_member_queue'),
      MemberQueueItem.fromJson,
    );
  }

  @override
  Future<List<BalanceCheckFailure>> checkBalances() async {
    return _list(
      await _client.rpc<dynamic>('check_balances'),
      BalanceCheckFailure.fromJson,
    );
  }

  @override
  Future<List<AuditEntry>> listAuditLog({
    required int limit,
    String? beforeId,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_audit_log',
      params: {'p_limit': limit, 'p_before_id': beforeId},
    );
    return _list(response, AuditEntry.fromJson);
  }

  @override
  Future<List<AdminSetting>> listAdminSettings() async {
    return _list(
      await _client.rpc<dynamic>('get_admin_settings'),
      AdminSetting.fromJson,
    );
  }

  @override
  Future<void> updateSetting({
    required String key,
    required Object value,
  }) async {
    await _client.rpc<dynamic>(
      'update_setting',
      params: {'p_key': key, 'p_value': value},
    );
  }

  @override
  Future<String?> createIdPhotoSignedUrl(String path) async {
    if (path.isEmpty) return null;
    return _client.storage.from('member-ids').createSignedUrl(path, 120);
  }

  @override
  Future<List<StaffDuty>> listDuties() async {
    return _list(await _client.rpc<dynamic>('list_duties'), StaffDuty.fromJson);
  }

  @override
  Future<List<StaffMember>> listStaff({String? query}) async {
    final items = _list(
      await _client.rpc<dynamic>('list_staff'),
      StaffMember.fromJson,
    );
    final needle = query?.trim().toLowerCase();
    if (needle == null || needle.isEmpty) return items;
    return items
        .where(
          (item) =>
              item.displayName.toLowerCase().contains(needle) ||
              (item.phone ?? '').contains(needle) ||
              item.roles.any((role) => role.contains(needle)),
        )
        .toList();
  }

  @override
  Future<List<StaffPerformance>> performance({
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _client.rpc<dynamic>(
      'get_staff_performance',
      params: {
        'p_from': from?.toUtc().toIso8601String(),
        'p_to': to?.toUtc().toIso8601String(),
      },
    );
    return _list(response, StaffPerformance.fromJson);
  }

  @override
  Future<void> upsertStaffProfile({
    required String userId,
    required String displayName,
    String? title,
    String? phone,
    bool active = true,
  }) async {
    await _client.rpc<dynamic>(
      'upsert_staff_profile',
      params: {
        'p_user_id': userId,
        'p_display_name': displayName,
        'p_title': title,
        'p_phone': phone,
        'p_active': active,
      },
    );
  }

  @override
  Future<void> assignDuty({
    required String userId,
    required String dutyCode,
  }) async {
    await _client.rpc<dynamic>(
      'assign_duty',
      params: {'p_user_id': userId, 'p_duty_code': dutyCode},
    );
  }

  @override
  Future<void> endDuty({
    required String userId,
    required String dutyCode,
  }) async {
    await _client.rpc<dynamic>(
      'end_duty',
      params: {'p_user_id': userId, 'p_duty_code': dutyCode},
    );
  }

  @override
  Future<void> deactivateStaff(String userId) async {
    await _client.rpc<dynamic>(
      'deactivate_staff',
      params: {'p_user_id': userId},
    );
  }

  @override
  Future<void> createStaff({
    required String phone,
    required String password,
    required String displayName,
    required String title,
    required String role,
  }) async {
    final response = await _client.functions.invoke(
      'admin-create-staff',
      body: {
        'phone': phone,
        'password': password,
        'display_name': displayName,
        'title': title,
        'role': role,
      },
    );
    final data = response.data;
    if (data is Map && data['error'] != null) {
      throw const ServerFailure();
    }
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => parse(item.cast<String, dynamic>()))
          .toList();
    }
    if (value is Map<dynamic, dynamic>) {
      return [parse(value.cast<String, dynamic>())];
    }
    throw const ServerFailure();
  }
}
