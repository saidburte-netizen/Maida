import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';

class SupabaseStaffRepository implements StaffRepository {
  SupabaseStaffRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PendingPurchaseRequest>> listPendingRequests() async {
    final response = await _client.rpc<dynamic>('list_pending_requests');
    if (response is Map) {
      return _list(response['items'], PendingPurchaseRequest.fromJson);
    }
    return _list(response, PendingPurchaseRequest.fromJson);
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
  Future<String?> createIdPhotoSignedUrl(String path) async {
    if (path.isEmpty) return null;
    return _client.storage.from('member-ids').createSignedUrl(path, 120);
  }

  @override
  Future<List<KycReviewItem>> listKycReviewQueue({
    String filter = 'all',
    int page = 0,
  }) async {
    final response = await _client.rpc<dynamic>(
      'get_review_queue',
      params: {'p_filter': filter, 'p_page': page},
    );
    if (response is! Map) throw const ServerFailure();
    return _list(response['items'], KycReviewItem.fromJson);
  }

  @override
  Future<KycReviewDetail> getKycSubmissionDetail(String submissionId) async {
    final response = await _client.functions.invoke(
      'kyc-submission-detail',
      body: {'submission_id': submissionId},
    );
    final raw = response.data;
    final data = raw is Map && raw['data'] is Map ? raw['data'] : raw;
    if (data is! Map) throw const ServerFailure();
    return KycReviewDetail.fromJson(data.cast<String, dynamic>());
  }

  @override
  Future<void> reviewKycDocument({
    required String documentId,
    required String decision,
    String? reason,
  }) async {
    await _client.rpc<dynamic>(
      'review_document',
      params: {
        'p_document_id': documentId,
        'p_decision': decision,
        'p_reason': reason,
      },
    );
  }

  @override
  Future<void> decideKycRegistration({
    required String submissionId,
    required String decision,
    String? reason,
    List<String>? documentIds,
  }) async {
    await _client.rpc<dynamic>(
      'decide_registration',
      params: {
        'p_submission_id': submissionId,
        'p_decision': decision,
        'p_reason': reason,
        'p_document_ids': documentIds,
      },
    );
  }

  @override
  Future<List<ProfitDistribution>> listProfitDistributions() async {
    final res = await _client.rpc<dynamic>('list_profit_distributions');
    return _list(res, ProfitDistribution.fromJson);
  }

  @override
  Future<ProfitDistributionReport> getProfitDistribution(String id) async {
    final res = await _client.rpc<dynamic>(
      'get_profit_distribution',
      params: {'p_id': id},
    );
    final map = (res as Map).cast<String, dynamic>();
    return ProfitDistributionReport.fromJson(map);
  }

  @override
  Future<void> createProfitDistribution({
    required String label,
    required String totalProfit,
    String? note,
  }) async {
    await _client.rpc<dynamic>(
      'create_profit_distribution',
      params: {'p_label': label, 'p_total_profit': totalProfit, 'p_note': note},
    );
  }

  @override
  Future<void> publishSharePrice({String reason = 'manual'}) async {
    await _client.rpc<dynamic>(
      'publish_share_price',
      params: {'p_reason': reason},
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
  Future<List<CashLedgerEntry>> listCashLedger({int limit = 50}) async {
    final res = await _client.rpc<dynamic>(
      'list_cash_ledger',
      params: {'p_limit': limit},
    );
    return _list(res, CashLedgerEntry.fromJson);
  }

  @override
  Future<List<VerifiedMember>> listVerifiedMembers() async {
    final rows = await _client
        .from('members')
        .select('id,member_no,full_name,phone')
        .eq('status', 'verified')
        .order('full_name');
    final holdingRows = await _client
        .from('member_holdings')
        .select('member_id,shares');
    final sharesByMember = <String, int>{
      for (final row in holdingRows)
        (row['member_id'] ?? '').toString():
            (row['shares'] as num?)?.toInt() ?? 0,
    };
    return rows
        .map(
          (row) => VerifiedMember(
            id: (row['id'] ?? '').toString(),
            memberNo: (row['member_no'] ?? '').toString(),
            fullName: (row['full_name'] ?? '').toString(),
            phone: row['phone'] as String?,
            shares: sharesByMember[(row['id'] ?? '').toString()] ?? 0,
          ),
        )
        .toList();
  }

  @override
  Future<ExchangeQuote> adminQuoteExchange({
    String? amount,
    int? shares,
  }) async {
    final response = await _client.rpc<dynamic>(
      'admin_quote_exchange',
      params: {'p_amount': amount, 'p_shares': shares},
    );
    return ExchangeQuote.fromJson(_one(response));
  }

  @override
  Future<ExchangeResult> adminIssueShares({
    required String memberId,
    required int shares,
    required String paymentRef,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'admin_issue_shares',
      params: {
        'p_member_id': memberId,
        'p_shares': shares,
        'p_payment_ref': paymentRef,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return ExchangeResult.fromJson(_one(response));
  }

  @override
  Future<ExchangeResult> adminRedeemShares({
    required String memberId,
    required int shares,
    required String paymentRef,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'admin_redeem_shares',
      params: {
        'p_member_id': memberId,
        'p_shares': shares,
        'p_payment_ref': paymentRef,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return ExchangeResult.fromJson(_one(response));
  }

  @override
  Future<ClearCashResult> adminClearUnbackedCash({
    required String memo,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'admin_clear_unbacked_cash',
      params: {'p_memo': memo, 'p_idempotency_key': idempotencyKey},
    );
    return ClearCashResult.fromJson(_one(response));
  }

  @override
  Future<SharePriceEditResult> adminSetSharePrice({
    required String targetPrice,
    required String reason,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'admin_set_share_price',
      params: {
        'p_target_price': targetPrice,
        'p_reason': reason,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return SharePriceEditResult.fromJson(_one(response));
  }

  @override
  Future<ShareAmountValueResult> adminSetShareAmountAndValue({
    required int totalShares,
    required String totalValue,
    required String reason,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'admin_set_share_amount_and_value',
      params: {
        'p_total_shares': totalShares,
        'p_total_value': totalValue,
        'p_reason': reason,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return ShareAmountValueResult.fromJson(_one(response));
  }

  @override
  Future<List<StaffMember>> listStaff() async {
    final response = await _client.rpc<dynamic>('list_staff');
    return _list(response, StaffMember.fromJson);
  }

  @override
  Future<void> createStaff({
    required String email,
    String? phone,
    required String password,
    required String displayName,
    String? title,
    required String role,
  }) async {
    await _invokeAdminStaff({
      'action': 'create',
      'email': email,
      'password': password,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      'display_name': displayName,
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      'role': role,
    });
  }

  @override
  Future<void> updateStaff({
    required String userId,
    required String displayName,
    String? title,
    String? phone,
    String? role,
    required bool active,
  }) async {
    await _invokeAdminStaff({
      'action': 'update',
      'user_id': userId,
      'display_name': displayName,
      'title': title ?? '',
      'phone': phone ?? '',
      if (role != null) 'role': role,
      'active': active,
    });
  }

  @override
  Future<void> resetPassword({
    required String userId,
    required String password,
  }) async {
    await _invokeAdminStaff({
      'action': 'reset_password',
      'user_id': userId,
      'password': password,
    });
  }

  @override
  Future<List<StaffSearchMember>> searchMembers(String query) async {
    final response = await _client.rpc<dynamic>(
      'admin_search_members',
      params: {'p_query': query.trim(), 'p_limit': 50},
    );
    final raw = response is Map ? response['items'] : response;
    return _list(raw, StaffSearchMember.fromJson);
  }

  @override
  Future<StaffTaskBoard> listMyTasks({
    String? queue,
    String? status,
    int limit = 100,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_my_staff_tasks',
      params: {'p_queue': queue, 'p_status': status, 'p_limit': limit},
    );
    return StaffTaskBoard.fromJson(_one(response));
  }

  @override
  Future<StaffTaskBoard> listAdminTasks({int limit = 100}) async {
    final response = await _client.rpc<dynamic>(
      'admin_list_staff_tasks',
      params: {'p_limit': limit},
    );
    return StaffTaskBoard.fromJson(_one(response));
  }

  @override
  Future<void> adminAssignTask({
    required String assigneeId,
    required String queue,
    required String title,
    String? description,
    required String priority,
    required String idempotencyKey,
  }) async {
    await _client.rpc<dynamic>(
      'admin_assign_staff_task',
      params: {
        'p_assignee_id': assigneeId,
        'p_queue': queue,
        'p_title': title,
        'p_description': description,
        'p_priority': priority,
        'p_idempotency_key': idempotencyKey,
      },
    );
  }

  @override
  Future<void> updateMyTask({
    required String taskId,
    required String status,
  }) async {
    await _client.rpc<dynamic>(
      'update_my_staff_task',
      params: {'p_task_id': taskId, 'p_status': status},
    );
  }

  @override
  Future<void> adminCancelTask(String taskId) async {
    await _client.rpc<dynamic>(
      'admin_cancel_staff_task',
      params: {'p_task_id': taskId},
    );
  }

  Future<void> _invokeAdminStaff(Map<String, dynamic> body) async {
    final response = await _client.functions.invoke(
      'admin-create-staff',
      body: body,
    );
    final data = response.data;
    if (data is Map && data['error'] != null) {
      throw const ServerFailure();
    }
  }

  static Map<String, dynamic> _one(Object? value) {
    if (value is Map) return value.cast<String, dynamic>();
    throw const ServerFailure();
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
