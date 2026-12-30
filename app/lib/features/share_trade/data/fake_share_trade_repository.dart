import 'dart:async';
import 'dart:typed_data';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_repository.dart';

class FakeShareTradeRepository implements ShareTradeRepository {
  FakeShareTradeRepository({
    this.currentUserId = 'member-1',
    this.memberName = 'Test Member',
    this.memberNo = 'MD-000001',
    ShareMarketSummary? summary,
    ShareAbout? about,
    ShareHoldingSummary? holding,
  }) : summary = summary ?? _defaultSummary(),
       about = about ?? _defaultAbout(),
       holding = holding ?? _defaultHolding();

  String currentUserId;
  String memberName;
  String memberNo;
  ShareMarketSummary summary;
  ShareAbout about;
  ShareHoldingSummary holding;
  final Map<String, List<ShareCandle>> candlesByInterval = {};
  List<TradeRequest> requests = [];
  final Map<String, List<TradeMessage>> messages = {};
  List<TradeReviewer> reviewers = [];
  bool marketClosed = false;
  double approvalLimit = 0;
  int _sequence = 0;

  Object? candlesError;
  Object? summaryError;
  Object? createError;
  Object? sendError;
  Object? approveError;
  Object? inboxError;

  int getCandlesCalls = 0;
  String? lastCandlesInterval;
  int createCalls = 0;
  int sendCalls = 0;
  int approveCalls = 0;
  String? lastCreateType;
  int? lastCreateShares;
  String? lastCreateKey;
  String? lastMessageBody;
  String? lastMessageAttachment;
  String? lastApproveRequestId;
  String? lastApproveKey;
  String? lastApprovePaymentReference;
  String? lastRejectReason;
  String? lastAssigneeId;
  String? lastPaymentReference;
  int cancelCalls = 0;
  int takeCalls = 0;
  int uploadCalls = 0;

  final _messageEvents = StreamController<void>.broadcast();
  final _requestEvents = StreamController<void>.broadcast();

  static ShareMarketSummary _defaultSummary() => ShareMarketSummary(
    price: '150.00',
    priceBasis: 'computed',
    change24hPercent: 2.5,
    change7dPercent: 5,
    change30dPercent: 12,
    high24h: '155.00',
    low24h: '145.00',
    volume24h: 12,
    allTimeHigh: '160.00',
    allTimeLow: '100.00',
    marketOpen: true,
    offerPrice: '100.00',
    lastPriceUpdate: DateTime.utc(2026, 12, 27, 9),
    asOf: DateTime.utc(2026, 12, 27, 9),
  );

  static ShareAbout _defaultAbout() => const ShareAbout(
    name: 'Maida SACCO share',
    authorizedShares: 1000,
    offeredShares: 1000,
    soldShares: 240,
    circulatingShares: 240,
    availableShares: 760,
    pooledCash: '36000.00',
    netOtherAssets: '0.00',
    totalNav: '36000.00',
    offerPrice: '100.00',
    livePrice: '150.00',
    priceBasis: 'computed',
    marketOpen: true,
    lastPriceUpdate: null,
    lastUpdatedAt: null,
  );

  static ShareHoldingSummary _defaultHolding() => const ShareHoldingSummary(
    shares: 12,
    currentValue: '1800.00',
    averageBuyPrice: '125.00',
    livePrice: '150.00',
  );

  List<ShareCandle> get defaultCandles {
    final now = DateTime.utc(2026, 12, 27, 9);
    return List.generate(70, (index) {
      final base = 120 + index * 0.45 + ((index % 5) - 2) * 1.2;
      final open = base;
      final close = base + ((index % 3) - 1) * 1.5;
      final high = (open > close ? open : close) + 1.1;
      final low = (open < close ? open : close) - 0.9;
      return ShareCandle(
        time: now.subtract(Duration(hours: 70 - index)),
        open: open.toStringAsFixed(2),
        high: high.toStringAsFixed(2),
        low: low.toStringAsFixed(2),
        close: close.toStringAsFixed(2),
        volume: index % 7 == 0 ? 0 : 2 + (index % 4),
      );
    });
  }

  List<ShareCandle> candlesFor(String interval) =>
      candlesByInterval[interval] ??
      (interval == '15m' ? defaultCandles.sublist(50) : defaultCandles);

  TradeRequest addRequest({
    required String id,
    TradeType type = TradeType.buy,
    int shares = 5,
    TradeStatus status = TradeStatus.open,
    String? memberId,
    int unread = 0,
    String? assignedTo,
    String? assignedName,
    String? paymentReference,
    String? secondConfirmedBy,
    String? receiptNumber,
  }) {
    final request = TradeRequest(
      id: id,
      type: type,
      sharesRequested: shares,
      status: status,
      receiptNumber:
          receiptNumber ??
          (status == TradeStatus.completed
              ? 'SHR-20261227-${id.toUpperCase()}'
              : null),
      memberId: memberId ?? currentUserId,
      memberName: memberName,
      memberNo: memberNo,
      quotedPrice: summary.price,
      pricePerShare: summary.price,
      amount: (double.parse(summary.price) * shares).toStringAsFixed(2),
      assignedTo: assignedTo,
      assignedName: assignedName,
      paymentReference: paymentReference,
      secondConfirmedBy: secondConfirmedBy,
      createdAt: DateTime.utc(2026, 12, 27, 8),
      updatedAt: DateTime.utc(2026, 12, 27, 8),
      unreadCount: unread,
    );
    requests.add(request);
    messages.putIfAbsent(
      id,
      () => [
        TradeMessage(
          id: 'sys-$id',
          requestId: id,
          senderId: memberId ?? currentUserId,
          senderRole: 'member',
          senderName: memberName,
          body:
              'Request created for $shares shares at quoted price '
              'ETB ${summary.price}.',
          isSystem: true,
          createdAt: DateTime.utc(2026, 12, 27, 8),
        ),
      ],
    );
    _emitRequests();
    return request;
  }

  int _next() => ++_sequence;

  TradeRequest _replace(TradeRequest next) {
    final index = requests.indexWhere((item) => item.id == next.id);
    if (index >= 0) requests[index] = next;
    _emitRequests();
    return next;
  }

  TradeRequest _find(String id) {
    for (final request in requests) {
      if (request.id == id) return request;
    }
    throw const ValidationFailure('not_found', 'Request not found');
  }

  void _emitRequests() {
    if (!_requestEvents.isClosed) _requestEvents.add(null);
  }

  void _emitMessages() {
    if (!_messageEvents.isClosed) _messageEvents.add(null);
  }

  void addMessage(TradeMessage message) {
    messages.putIfAbsent(message.requestId, () => []).add(message);
    if (message.senderRole == 'staff') {
      final request = _find(message.requestId);
      _replace(request.copyWith(unreadCount: request.unreadCount + 1));
    }
    _emitMessages();
  }

  @override
  Future<ShareCandles> getCandles({
    required String interval,
    DateTime? from,
    DateTime? to,
  }) async {
    getCandlesCalls++;
    lastCandlesInterval = interval;
    if (candlesError != null) throw candlesError!;
    final list = candlesFor(interval);
    return ShareCandles(
      interval: interval,
      from: list.isEmpty ? null : list.first.time,
      to: list.isEmpty ? null : list.last.time.add(const Duration(hours: 1)),
      snapshotCount: list.where((candle) => candle.volume > 0).length,
      candles: list,
    );
  }

  @override
  Future<ShareMarketSummary> getMarketSummary() async {
    if (summaryError != null) throw summaryError!;
    return summary;
  }

  @override
  Future<ShareAbout> getAbout() async => about;

  @override
  Future<ShareHoldingSummary> getHoldingSummary() async => holding;

  @override
  Future<TradeRequest> createRequest({
    required String type,
    required int shares,
    required String idempotencyKey,
  }) async {
    createCalls++;
    lastCreateType = type;
    lastCreateShares = shares;
    lastCreateKey = idempotencyKey;
    if (createError != null) throw createError!;
    if (marketClosed) throw const MarketClosedFailure();
    final id = 'req-${_next()}';
    return addRequest(
      id: id,
      type: tradeTypeFromString(type),
      shares: shares,
      status: TradeStatus.open,
    );
  }

  @override
  Future<TradeRequestList> listMyRequests({String? status}) async {
    final items = requests
        .where(
          (request) =>
              request.memberId == currentUserId &&
              (status == null || tradeStatusValue(request.status) == status),
        )
        .toList();
    final counts = <String, int>{};
    for (final request in requests.where(
      (request) => request.memberId == currentUserId,
    )) {
      final key = tradeStatusValue(request.status);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return TradeRequestList(items: items, counts: counts, total: items.length);
  }

  @override
  Future<TradeRequest> getRequestDetail(String requestId) async =>
      _find(requestId);

  @override
  Future<TradeMessageList> listMessages(
    String requestId, {
    bool markRead = true,
  }) async {
    _find(requestId);
    final list = messages.putIfAbsent(requestId, () => []);
    var unread = 0;
    if (markRead) {
      for (var i = 0; i < list.length; i++) {
        final message = list[i];
        final isStaff = message.senderRole == 'staff';
        final own = message.senderId == currentUserId;
        if (!own && !message.isSystem && message.readAt == null) {
          list[i] = TradeMessage(
            id: message.id,
            requestId: message.requestId,
            senderId: message.senderId,
            senderRole: message.senderRole,
            senderName: message.senderName,
            body: message.body,
            attachmentPath: message.attachmentPath,
            isSystem: message.isSystem,
            createdAt: message.createdAt,
            readAt: DateTime.utc(2026, 12, 27, 10),
          );
          if (isStaff) unread++;
        }
      }
      final request = _find(requestId);
      if (request.unreadCount != 0) {
        _replace(request.copyWith(unreadCount: 0));
      }
    } else {
      unread = list
          .where(
            (message) =>
                message.senderRole == 'staff' &&
                message.senderId != currentUserId &&
                message.readAt == null,
          )
          .length;
    }
    list.sort((a, b) {
      final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return left.compareTo(right);
    });
    return TradeMessageList(
      items: List.unmodifiable(list),
      requestId: requestId,
      unreadCount: unread,
    );
  }

  @override
  Future<TradeMessage> sendMessage(
    String requestId, {
    required String body,
    String? attachmentPath,
  }) async {
    sendCalls++;
    lastMessageBody = body;
    lastMessageAttachment = attachmentPath;
    if (sendError != null) throw sendError!;
    final request = _find(requestId);
    if (request.isTerminal) {
      throw const ConflictFailure('conflict', 'This share request is closed');
    }
    final isStaff = currentUserId.startsWith('staff');
    final message = TradeMessage(
      id: 'msg-${_next()}',
      requestId: requestId,
      senderId: currentUserId,
      senderRole: isStaff ? 'staff' : 'member',
      senderName: isStaff ? 'SACCO staff' : memberName,
      body: body.trim().isEmpty && attachmentPath != null
          ? 'Attached proof'
          : body.trim(),
      attachmentPath: attachmentPath,
      createdAt: DateTime.utc(2026, 12, 27, 9, 30),
    );
    messages.putIfAbsent(requestId, () => []).add(message);
    _emitMessages();
    return message;
  }

  @override
  Future<TradeRequest> cancelRequest(String requestId) async {
    cancelCalls++;
    final request = _find(requestId);
    if (!request.isActive) {
      throw const ConflictFailure('conflict', 'request is already closed');
    }
    final next = request.copyWith(
      status: TradeStatus.cancelled,
      cancelledAt: DateTime.utc(2026, 12, 27, 9, 40),
    );
    messages
        .putIfAbsent(requestId, () => [])
        .add(
          TradeMessage(
            id: 'sys-cancel-${_next()}',
            requestId: requestId,
            senderId: currentUserId,
            senderRole: 'member',
            body:
                'Request cancelled by member (${request.sharesRequested} shares).',
            isSystem: true,
            createdAt: DateTime.utc(2026, 12, 27, 9, 40),
          ),
        );
    _emitMessages();
    return _replace(next);
  }

  @override
  Future<String> uploadAttachment({
    required String requestId,
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) async {
    uploadCalls++;
    final safe = fileName.replaceAll(RegExp('[^a-zA-Z0-9._-]'), '_');
    return '$requestId/$safe';
  }

  @override
  Future<String?> attachmentSignedUrl(String path) async =>
      path.isEmpty ? null : 'https://example.test/storage/$path';

  @override
  Future<TradeInbox> listInbox({
    String filter = 'open',
    int limit = 100,
  }) async {
    if (inboxError != null) throw inboxError!;
    bool matches(TradeRequest request) => switch (filter) {
      'open' => request.status == TradeStatus.open,
      'in_review' => request.status == TradeStatus.inReview,
      'mine' =>
        request.assignedTo == currentUserId &&
            (request.status == TradeStatus.open ||
                request.status == TradeStatus.inReview),
      'completed' => request.status == TradeStatus.completed,
      'rejected' => request.status == TradeStatus.rejected,
      'cancelled' => request.status == TradeStatus.cancelled,
      _ => true,
    };
    final items = requests.where(matches).take(limit).toList();
    int count(TradeStatus status) =>
        requests.where((request) => request.status == status).length;
    final unread = messages.entries.where((entry) {
      final request = requests.where((r) => r.id == entry.key).firstOrNull;
      return request != null &&
          entry.value.any(
            (message) =>
                message.senderRole == 'member' &&
                message.senderId != currentUserId &&
                message.readAt == null,
          );
    }).length;
    return TradeInbox(
      items: items,
      counts: {
        'open': count(TradeStatus.open),
        'in_review': count(TradeStatus.inReview),
        'mine': requests
            .where(
              (request) =>
                  request.assignedTo == currentUserId &&
                  (request.status == TradeStatus.open ||
                      request.status == TradeStatus.inReview),
            )
            .length,
        'completed': count(TradeStatus.completed),
      },
      unreadTotal: unread,
      filter: filter,
      total: items.length,
    );
  }

  @override
  Future<TradeRequest> takeRequest(String requestId) async {
    takeCalls++;
    final request = _find(requestId);
    if (!request.isActive) {
      throw const ConflictFailure('conflict', 'request is already closed');
    }
    return _replace(
      request.copyWith(
        status: TradeStatus.inReview,
        assignedTo: currentUserId,
        assignedName: 'SACCO staff',
      ),
    );
  }

  @override
  Future<TradeRequest> assignRequest({
    required String requestId,
    required String assigneeId,
  }) async {
    lastAssigneeId = assigneeId;
    final request = _find(requestId);
    final reviewer = reviewers.where((r) => r.userId == assigneeId).firstOrNull;
    return _replace(
      request.copyWith(
        status: TradeStatus.inReview,
        assignedTo: assigneeId,
        assignedName: reviewer?.displayName ?? 'SACCO staff',
      ),
    );
  }

  @override
  Future<TradeRequest> setPaymentReference({
    required String requestId,
    required String paymentReference,
  }) async {
    lastPaymentReference = paymentReference;
    return _replace(
      _find(requestId).copyWith(paymentReference: paymentReference),
    );
  }

  @override
  Future<TradeRequest> confirmApproval(String requestId) async {
    final request = _find(requestId);
    if (request.secondConfirmedBy != null &&
        request.secondConfirmedBy != currentUserId) {
      throw const ConflictFailure(
        'conflict',
        'request already has a second confirmation',
      );
    }
    return _replace(
      request.copyWith(
        secondConfirmedBy: currentUserId,
        secondConfirmedAt: DateTime.utc(2026, 12, 27, 9, 45),
      ),
    );
  }

  @override
  Future<TradeRequest> rejectRequest({
    required String requestId,
    required String reason,
  }) async {
    lastRejectReason = reason;
    final request = _find(requestId);
    final next = request.copyWith(
      status: TradeStatus.rejected,
      rejectionReason: reason,
      reviewedBy: currentUserId,
      reviewedAt: DateTime.utc(2026, 12, 27, 9, 50),
    );
    messages
        .putIfAbsent(requestId, () => [])
        .add(
          TradeMessage(
            id: 'sys-reject-${_next()}',
            requestId: requestId,
            senderId: currentUserId,
            senderRole: 'staff',
            body: 'Request rejected: $reason',
            isSystem: true,
            createdAt: DateTime.utc(2026, 12, 27, 9, 50),
          ),
        );
    _emitMessages();
    return _replace(next);
  }

  @override
  Future<TradeApprovalResult> approveRequest({
    required String requestId,
    required String idempotencyKey,
    String? paymentReference,
  }) async {
    approveCalls++;
    lastApproveRequestId = requestId;
    lastApproveKey = idempotencyKey;
    lastApprovePaymentReference = paymentReference;
    if (approveError != null) throw approveError!;
    if (marketClosed) throw const MarketClosedFailure();
    final request = _find(requestId);
    if (request.status == TradeStatus.completed &&
        request.receiptNumber != null) {
      return TradeApprovalResult(
        requestId: requestId,
        type: request.type,
        status: request.status,
        shares: request.sharesRequested,
        receiptNumber: request.receiptNumber!,
        pricePerShare: request.approvedPrice ?? summary.price,
        amount: request.approvedAmount ?? request.amount ?? '0.00',
        paymentReference: request.paymentReference,
        shareLedgerId: request.shareLedgerId,
        cashLedgerId: request.cashLedgerId,
        request: request,
      );
    }
    if (!request.isActive) {
      throw const ConflictFailure('conflict', 'request is already closed');
    }
    final price = double.parse(summary.price);
    final amount = price * request.sharesRequested;
    if (approvalLimit > 0 &&
        amount > approvalLimit &&
        (request.secondConfirmedBy == null ||
            request.secondConfirmedBy == currentUserId)) {
      throw const SecondConfirmationFailure();
    }
    final payment = (paymentReference?.trim().isNotEmpty ?? false)
        ? paymentReference!.trim()
        : request.paymentReference;
    if (request.type == TradeType.buy && (payment == null || payment.isEmpty)) {
      throw const ValidationFailure(
        'validation_failed',
        'payment reference is required to approve a buy request',
      );
    }
    final ref = payment ?? 'SALE-${request.id}';
    final receipt = 'SHR-20261227-${request.id}';
    final next = request.copyWith(
      status: TradeStatus.completed,
      approvedPrice: price.toStringAsFixed(2),
      approvedAmount: amount.toStringAsFixed(2),
      approvedBy: currentUserId,
      approvedAt: DateTime.utc(2026, 12, 27, 10),
      shareLedgerId: 'share-${request.id}',
      cashLedgerId: 'cash-${request.id}',
      receiptNumber: receipt,
      paymentReference: ref,
      reviewedBy: currentUserId,
      reviewedAt: DateTime.utc(2026, 12, 27, 10),
      completedAt: DateTime.utc(2026, 12, 27, 10),
    );
    messages
        .putIfAbsent(requestId, () => [])
        .add(
          TradeMessage(
            id: 'sys-approve-${_next()}',
            requestId: requestId,
            senderId: currentUserId,
            senderRole: 'staff',
            body:
                'Request completed: ${request.sharesRequested} shares at final '
                'price ETB ${price.toStringAsFixed(2)} = ETB '
                '${amount.toStringAsFixed(2)}. Receipt $receipt. Payment '
                'reference: $ref.',
            isSystem: true,
            createdAt: DateTime.utc(2026, 12, 27, 10),
          ),
        );
    final updated = _replace(next);
    final delta = request.type == TradeType.buy
        ? request.sharesRequested
        : -request.sharesRequested;
    final newShares = holding.shares + delta;
    holding = ShareHoldingSummary(
      shares: newShares,
      currentValue: (newShares * price).toStringAsFixed(2),
      averageBuyPrice: holding.averageBuyPrice,
      livePrice: summary.price,
      asOf: DateTime.utc(2026, 12, 27, 10),
    );
    _emitMessages();
    return TradeApprovalResult(
      requestId: requestId,
      type: request.type,
      status: TradeStatus.completed,
      shares: request.sharesRequested,
      receiptNumber: receipt,
      pricePerShare: price.toStringAsFixed(2),
      amount: amount.toStringAsFixed(2),
      paymentReference: ref,
      shareLedgerId: next.shareLedgerId,
      cashLedgerId: next.cashLedgerId,
      version: 2,
      completedAt: next.completedAt,
      request: updated,
    );
  }

  @override
  Future<List<TradeReviewer>> listReviewers() async => reviewers;

  @override
  Future<TradeReviewer> setReviewer({
    required String userId,
    required bool enabled,
  }) async {
    final next = List<TradeReviewer>.of(reviewers);
    final index = next.indexWhere((reviewer) => reviewer.userId == userId);
    final existing = index >= 0 ? next[index] : null;
    final updated = TradeReviewer(
      userId: userId,
      displayName: existing?.displayName ?? 'Staff member',
      email: existing?.email ?? '',
      roles: existing?.roles ?? const ['support'],
      active: existing?.active ?? true,
      reviewer: enabled,
    );
    if (index >= 0) {
      next[index] = updated;
    } else {
      next.add(updated);
    }
    reviewers = next;
    return updated;
  }

  @override
  Stream<void> watchMessages(String requestId) => _messageEvents.stream;

  @override
  Stream<void> watchRequests({String? memberId}) => _requestEvents.stream;
}
