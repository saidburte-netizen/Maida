import 'dart:typed_data';

import 'share_trade_models.dart';

abstract class ShareTradeRepository {
  Future<ShareCandles> getCandles({
    required String interval,
    DateTime? from,
    DateTime? to,
  });

  Future<ShareMarketSummary> getMarketSummary();

  Future<ShareAbout> getAbout();

  Future<ShareHoldingSummary> getHoldingSummary();

  Future<TradeRequest> createRequest({
    required String type,
    required int shares,
    required String idempotencyKey,
  });

  Future<TradeRequestList> listMyRequests({String? status});

  Future<TradeRequest> getRequestDetail(String requestId);

  Future<TradeMessageList> listMessages(
    String requestId, {
    bool markRead = true,
  });

  Future<TradeMessage> sendMessage(
    String requestId, {
    required String body,
    String? attachmentPath,
  });

  Future<TradeRequest> cancelRequest(String requestId);

  Future<String> uploadAttachment({
    required String requestId,
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  });

  Future<String?> attachmentSignedUrl(String path);

  Future<TradeInbox> listInbox({String filter = 'open', int limit = 100});

  Future<TradeRequest> takeRequest(String requestId);

  Future<TradeRequest> assignRequest({
    required String requestId,
    required String assigneeId,
  });

  Future<TradeRequest> setPaymentReference({
    required String requestId,
    required String paymentReference,
  });

  Future<TradeRequest> confirmApproval(String requestId);

  Future<TradeRequest> rejectRequest({
    required String requestId,
    required String reason,
  });

  Future<TradeApprovalResult> approveRequest({
    required String requestId,
    required String idempotencyKey,
    String? paymentReference,
  });

  Future<List<TradeReviewer>> listReviewers();

  Future<TradeReviewer> setReviewer({
    required String userId,
    required bool enabled,
  });

  Stream<void> watchMessages(String requestId);

  Stream<void> watchRequests({String? memberId});
}
