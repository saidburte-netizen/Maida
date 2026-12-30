import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_repository.dart';

class SupabaseShareTradeRepository implements ShareTradeRepository {
  SupabaseShareTradeRepository(this._client);

  static const bucket = 'share-request-attachments';

  final SupabaseClient _client;

  @override
  Future<ShareCandles> getCandles({
    required String interval,
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _client.rpc<dynamic>(
      'get_share_candles',
      params: {
        'p_interval': interval,
        'p_from': from?.toUtc().toIso8601String(),
        'p_to': to?.toUtc().toIso8601String(),
      },
    );
    return ShareCandles.fromJson(_map(response));
  }

  @override
  Future<ShareMarketSummary> getMarketSummary() async {
    final response = await _client.rpc<dynamic>('get_share_market_summary');
    return ShareMarketSummary.fromJson(_map(response));
  }

  @override
  Future<ShareAbout> getAbout() async {
    final response = await _client.rpc<dynamic>('get_share_about');
    return ShareAbout.fromJson(_map(response));
  }

  @override
  Future<ShareHoldingSummary> getHoldingSummary() async {
    final response = await _client.rpc<dynamic>('get_my_share_holding_summary');
    return ShareHoldingSummary.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> createRequest({
    required String type,
    required int shares,
    required String idempotencyKey,
  }) async {
    final response = await _client.rpc<dynamic>(
      'create_share_request',
      params: {
        'p_type': type,
        'p_shares': shares,
        'p_idempotency_key': idempotencyKey,
      },
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeRequestList> listMyRequests({String? status}) async {
    final response = await _client.rpc<dynamic>(
      'list_my_share_requests',
      params: {'p_status': status},
    );
    return TradeRequestList.fromResponse(response);
  }

  @override
  Future<TradeRequest> getRequestDetail(String requestId) async {
    final response = await _client.rpc<dynamic>(
      'get_share_request_detail',
      params: {'p_request_id': requestId},
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeMessageList> listMessages(
    String requestId, {
    bool markRead = true,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_share_request_messages',
      params: {'p_request_id': requestId, 'p_mark_read': markRead},
    );
    return TradeMessageList.fromJson(_map(response));
  }

  @override
  Future<TradeMessage> sendMessage(
    String requestId, {
    required String body,
    String? attachmentPath,
  }) async {
    final response = await _client.rpc<dynamic>(
      'send_share_request_message',
      params: {
        'p_request_id': requestId,
        'p_body': body,
        'p_attachment_path': attachmentPath,
      },
    );
    return TradeMessage.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> cancelRequest(String requestId) async {
    final response = await _client.rpc<dynamic>(
      'cancel_share_request',
      params: {'p_request_id': requestId},
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<String> uploadAttachment({
    required String requestId,
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) async {
    final dot = fileName.lastIndexOf('.');
    final rawExt = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : 'jpg';
    final ext = RegExp(r'^[a-z0-9]{1,5}$').hasMatch(rawExt) ? rawExt : 'jpg';
    final path = '$requestId/${Idempotency.next()}.$ext';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType ?? 'image/jpeg',
            upsert: true,
          ),
        );
    return path;
  }

  @override
  Future<String?> attachmentSignedUrl(String path) async {
    if (path.trim().isEmpty) return null;
    try {
      return await _client.storage.from(bucket).createSignedUrl(path, 120);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<TradeInbox> listInbox({
    String filter = 'open',
    int limit = 100,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_share_trade_requests',
      params: {'p_filter': filter, 'p_limit': limit},
    );
    return TradeInbox.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> takeRequest(String requestId) async {
    final response = await _client.rpc<dynamic>(
      'take_share_request',
      params: {'p_request_id': requestId},
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> assignRequest({
    required String requestId,
    required String assigneeId,
  }) async {
    final response = await _client.rpc<dynamic>(
      'assign_share_request',
      params: {'p_request_id': requestId, 'p_assignee_id': assigneeId},
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> setPaymentReference({
    required String requestId,
    required String paymentReference,
  }) async {
    final response = await _client.rpc<dynamic>(
      'set_share_request_payment_reference',
      params: {
        'p_request_id': requestId,
        'p_payment_reference': paymentReference,
      },
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> confirmApproval(String requestId) async {
    final response = await _client.rpc<dynamic>(
      'confirm_share_request_approval',
      params: {'p_request_id': requestId},
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeRequest> rejectRequest({
    required String requestId,
    required String reason,
  }) async {
    final response = await _client.rpc<dynamic>(
      'reject_share_trade_request',
      params: {'p_request_id': requestId, 'p_reason': reason},
    );
    return TradeRequest.fromJson(_map(response));
  }

  @override
  Future<TradeApprovalResult> approveRequest({
    required String requestId,
    required String idempotencyKey,
    String? paymentReference,
  }) async {
    final response = await _client.rpc<dynamic>(
      'approve_share_request',
      params: {
        'p_request_id': requestId,
        'p_idempotency_key': idempotencyKey,
        'p_payment_reference': paymentReference,
      },
    );
    return TradeApprovalResult.fromJson(_map(response));
  }

  @override
  Future<List<TradeReviewer>> listReviewers() async {
    final response = await _client.rpc<dynamic>('list_share_trade_reviewers');
    final map = response is Map ? response.cast<String, dynamic>() : null;
    final raw = map != null ? map['items'] : response;
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((row) => TradeReviewer.fromJson(row.cast<String, dynamic>()))
          .toList();
    }
    return const [];
  }

  @override
  Future<TradeReviewer> setReviewer({
    required String userId,
    required bool enabled,
  }) async {
    final response = await _client.rpc<dynamic>(
      'set_share_trade_reviewer',
      params: {'p_user_id': userId, 'p_enabled': enabled},
    );
    final map = _map(response);
    final reviewers = await listReviewers();
    for (final reviewer in reviewers) {
      if (reviewer.userId == userId) return reviewer;
    }
    return TradeReviewer(
      userId: userId,
      displayName: '',
      email: '',
      roles: const [],
      active: true,
      reviewer: map['reviewer'] as bool? ?? enabled,
    );
  }

  @override
  Stream<void> watchMessages(String requestId) {
    return _client
        .from('share_request_messages')
        .stream(primaryKey: const ['id'])
        .eq('request_id', requestId)
        .map((_) {})
        .handleError((Object _) {});
  }

  @override
  Stream<void> watchRequests({String? memberId}) {
    final stream = _client
        .from('share_requests')
        .stream(primaryKey: const ['id']);
    final filtered = memberId == null
        ? stream
        : stream.eq('member_id', memberId);
    return filtered.map((_) {}).handleError((Object _) {});
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.cast<String, dynamic>();
    throw const ServerFailure();
  }
}
