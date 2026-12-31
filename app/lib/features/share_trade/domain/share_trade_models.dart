enum TradeType { buy, sell }

TradeType tradeTypeFromString(String? value) {
  return value == 'sell' ? TradeType.sell : TradeType.buy;
}

String tradeTypeValue(TradeType type) =>
    type == TradeType.sell ? 'sell' : 'buy';

enum TradeStatus {
  open,
  inReview,
  approved,
  completed,
  rejected,
  cancelled,
  unknown,
}

TradeStatus tradeStatusFromString(String? value) {
  return switch (value) {
    'open' => TradeStatus.open,
    'in_review' => TradeStatus.inReview,
    'approved' => TradeStatus.approved,
    'completed' || 'confirmed' => TradeStatus.completed,
    'rejected' => TradeStatus.rejected,
    'cancelled' => TradeStatus.cancelled,
    _ => TradeStatus.unknown,
  };
}

String tradeStatusValue(TradeStatus status) {
  return switch (status) {
    TradeStatus.open => 'open',
    TradeStatus.inReview => 'in_review',
    TradeStatus.approved => 'approved',
    TradeStatus.completed => 'completed',
    TradeStatus.rejected => 'rejected',
    TradeStatus.cancelled => 'cancelled',
    TradeStatus.unknown => 'unknown',
  };
}

class TradeRequest {
  const TradeRequest({
    required this.id,
    required this.type,
    required this.sharesRequested,
    required this.status,
    this.memberId,
    this.memberName,
    this.memberNo,
    this.quotedPrice,
    this.pricePerShare,
    this.amount,
    this.assignedTo,
    this.assignedName,
    this.paymentReference,
    this.rejectionReason,
    this.idempotencyKey,
    this.approvedPrice,
    this.approvedAmount,
    this.approvedBy,
    this.approvedAt,
    this.secondConfirmedBy,
    this.secondConfirmedAt,
    this.shareLedgerId,
    this.cashLedgerId,
    this.receiptNumber,
    this.reviewedBy,
    this.reviewedAt,
    this.completedAt,
    this.cancelledAt,
    this.createdAt,
    this.updatedAt,
    this.unreadCount = 0,
  });

  factory TradeRequest.fromJson(Map<String, dynamic> json) {
    final kind = json['kind'] as String?;
    final rawType = json['type'] ?? json['request_type'];
    final type = rawType is String && rawType.isNotEmpty
        ? tradeTypeFromString(rawType)
        : (kind == 'redemption' ? TradeType.sell : TradeType.buy);
    String? str(Object? value) => value?.toString();
    return TradeRequest(
      id: str(json['id']) ?? '',
      type: type,
      sharesRequested:
          (json['shares_requested'] as num?)?.toInt() ??
          (json['shares'] as num?)?.toInt() ??
          0,
      status: tradeStatusFromString(str(json['status'])),
      memberId: str(json['member_id']),
      memberName: str(json['member_name'] ?? json['full_name']),
      memberNo: str(json['member_no']),
      quotedPrice: str(json['quoted_price'] ?? json['price_per_share']),
      pricePerShare: str(json['price_per_share'] ?? json['quoted_price']),
      amount: str(json['amount']),
      assignedTo: str(json['assigned_to']),
      assignedName: str(json['assigned_name']),
      paymentReference: str(json['payment_reference'] ?? json['payment_ref']),
      rejectionReason: str(json['rejection_reason']),
      idempotencyKey: str(json['idempotency_key']),
      approvedPrice: str(json['approved_price']),
      approvedAmount: str(json['approved_amount']),
      approvedBy: str(json['approved_by']),
      approvedAt: DateTime.tryParse(str(json['approved_at']) ?? ''),
      secondConfirmedBy: str(json['second_confirmed_by']),
      secondConfirmedAt: DateTime.tryParse(
        str(json['second_confirmed_at']) ?? '',
      ),
      shareLedgerId: str(json['share_ledger_id']),
      cashLedgerId: str(json['cash_ledger_id']),
      receiptNumber: str(json['receipt_number']),
      reviewedBy: str(json['reviewed_by']),
      reviewedAt: DateTime.tryParse(str(json['reviewed_at']) ?? ''),
      completedAt: DateTime.tryParse(str(json['completed_at']) ?? ''),
      cancelledAt: DateTime.tryParse(str(json['cancelled_at']) ?? ''),
      createdAt: DateTime.tryParse(str(json['created_at']) ?? ''),
      updatedAt: DateTime.tryParse(str(json['updated_at']) ?? ''),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final TradeType type;
  final int sharesRequested;
  final TradeStatus status;
  final String? memberId;
  final String? memberName;
  final String? memberNo;
  final String? quotedPrice;
  final String? pricePerShare;
  final String? amount;
  final String? assignedTo;
  final String? assignedName;
  final String? paymentReference;
  final String? rejectionReason;
  final String? idempotencyKey;
  final String? approvedPrice;
  final String? approvedAmount;
  final String? approvedBy;
  final DateTime? approvedAt;
  final String? secondConfirmedBy;
  final DateTime? secondConfirmedAt;
  final String? shareLedgerId;
  final String? cashLedgerId;
  final String? receiptNumber;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int unreadCount;

  bool get isTerminal =>
      status == TradeStatus.completed ||
      status == TradeStatus.rejected ||
      status == TradeStatus.cancelled;

  bool get isActive =>
      status == TradeStatus.open ||
      status == TradeStatus.inReview ||
      status == TradeStatus.approved;

  bool get hasSecondConfirmation => secondConfirmedBy != null;

  String? get finalPrice => approvedPrice ?? quotedPrice ?? pricePerShare;

  String? get finalAmount => approvedAmount ?? amount;

  TradeRequest copyWith({
    TradeStatus? status,
    String? assignedTo,
    String? assignedName,
    String? paymentReference,
    String? rejectionReason,
    String? approvedPrice,
    String? approvedAmount,
    String? approvedBy,
    DateTime? approvedAt,
    String? secondConfirmedBy,
    DateTime? secondConfirmedAt,
    String? shareLedgerId,
    String? cashLedgerId,
    String? receiptNumber,
    String? reviewedBy,
    DateTime? reviewedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    DateTime? updatedAt,
    int? unreadCount,
  }) {
    return TradeRequest(
      id: id,
      type: type,
      sharesRequested: sharesRequested,
      status: status ?? this.status,
      memberId: memberId,
      memberName: memberName,
      memberNo: memberNo,
      quotedPrice: quotedPrice,
      pricePerShare: pricePerShare,
      amount: amount,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedName: assignedName ?? this.assignedName,
      paymentReference: paymentReference ?? this.paymentReference,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      idempotencyKey: idempotencyKey,
      approvedPrice: approvedPrice ?? this.approvedPrice,
      approvedAmount: approvedAmount ?? this.approvedAmount,
      approvedBy: approvedBy ?? this.approvedBy,
      approvedAt: approvedAt ?? this.approvedAt,
      secondConfirmedBy: secondConfirmedBy ?? this.secondConfirmedBy,
      secondConfirmedAt: secondConfirmedAt ?? this.secondConfirmedAt,
      shareLedgerId: shareLedgerId ?? this.shareLedgerId,
      cashLedgerId: cashLedgerId ?? this.cashLedgerId,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      completedAt: completedAt ?? this.completedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

class TradeRequestList {
  const TradeRequestList({
    required this.items,
    required this.counts,
    required this.total,
  });

  factory TradeRequestList.fromJson(Map<String, dynamic> json) {
    return TradeRequestList(
      items: _parseItems(json['items'], TradeRequest.fromJson),
      counts: _parseCounts(json['counts']),
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  factory TradeRequestList.fromResponse(Object? response) {
    if (response is Map) {
      return TradeRequestList.fromJson(response.cast<String, dynamic>());
    }
    final items = _parseItems(response, TradeRequest.fromJson);
    return TradeRequestList(
      items: items,
      counts: const {},
      total: items.length,
    );
  }

  final List<TradeRequest> items;
  final Map<String, int> counts;
  final int total;

  int get unreadTotal => items.fold(0, (sum, item) => sum + item.unreadCount);
}

class TradeInbox {
  const TradeInbox({
    required this.items,
    required this.counts,
    required this.unreadTotal,
    required this.filter,
    required this.total,
  });

  factory TradeInbox.fromJson(Map<String, dynamic> json) {
    return TradeInbox(
      items: _parseItems(json['items'], TradeRequest.fromJson),
      counts: _parseCounts(json['counts']),
      unreadTotal: (json['unread_total'] as num?)?.toInt() ?? 0,
      filter: json['filter'] as String? ?? 'open',
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  final List<TradeRequest> items;
  final Map<String, int> counts;
  final int unreadTotal;
  final String filter;
  final int total;
}

class TradeReviewer {
  const TradeReviewer({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.roles,
    required this.active,
    required this.reviewer,
  });

  factory TradeReviewer.fromJson(Map<String, dynamic> json) {
    return TradeReviewer(
      userId: json['user_id']?.toString() ?? '',
      displayName: json['display_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      roles: (json['roles'] as List?)?.whereType<String>().toList() ?? const [],
      active: json['active'] as bool? ?? true,
      reviewer: json['reviewer'] as bool? ?? false,
    );
  }

  final String userId;
  final String displayName;
  final String email;
  final List<String> roles;
  final bool active;
  final bool reviewer;
}

class TradeMessage {
  const TradeMessage({
    required this.id,
    required this.requestId,
    required this.senderId,
    required this.senderRole,
    required this.body,
    this.senderName,
    this.attachmentPath,
    this.isSystem = false,
    this.createdAt,
    this.readAt,
  });

  factory TradeMessage.fromJson(Map<String, dynamic> json) {
    return TradeMessage(
      id: json['id']?.toString() ?? '',
      requestId: json['request_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      senderRole: json['sender_role'] as String? ?? 'member',
      senderName: json['sender_name'] as String?,
      body: json['body'] as String? ?? '',
      attachmentPath: json['attachment_path'] as String?,
      isSystem: json['is_system'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      readAt: DateTime.tryParse(json['read_at'] as String? ?? ''),
    );
  }

  final String id;
  final String requestId;
  final String senderId;
  final String senderRole;
  final String? senderName;
  final String body;
  final String? attachmentPath;
  final bool isSystem;
  final DateTime? createdAt;
  final DateTime? readAt;

  bool get isStaff => senderRole == 'staff';
  bool get hasAttachment =>
      attachmentPath != null && attachmentPath!.trim().isNotEmpty;
}

class TradeMessageList {
  const TradeMessageList({
    required this.items,
    required this.requestId,
    required this.unreadCount,
  });

  factory TradeMessageList.fromJson(Map<String, dynamic> json) {
    return TradeMessageList(
      items: _parseItems(json['items'], TradeMessage.fromJson),
      requestId: json['request_id']?.toString() ?? '',
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  final List<TradeMessage> items;
  final String requestId;
  final int unreadCount;
}

class ShareCandle {
  const ShareCandle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  factory ShareCandle.fromJson(Map<String, dynamic> json) {
    return ShareCandle(
      time:
          DateTime.tryParse(
            (json['time'] ?? json['bucket'] ?? '').toString(),
          ) ??
          DateTime.now().toUtc(),
      open: (json['open'] ?? '0.00').toString(),
      high: (json['high'] ?? '0.00').toString(),
      low: (json['low'] ?? '0.00').toString(),
      close: (json['close'] ?? '0.00').toString(),
      volume: (json['volume'] as num?)?.toInt() ?? 0,
    );
  }

  final DateTime time;
  final String open;
  final String high;
  final String low;
  final String close;
  final int volume;

  double get openValue => double.tryParse(open) ?? 0;
  double get highValue => double.tryParse(high) ?? 0;
  double get lowValue => double.tryParse(low) ?? 0;
  double get closeValue => double.tryParse(close) ?? 0;
  bool get isBullish => closeValue >= openValue;
}

class ShareCandles {
  const ShareCandles({
    required this.interval,
    required this.from,
    required this.to,
    required this.snapshotCount,
    required this.candles,
  });

  factory ShareCandles.fromJson(Map<String, dynamic> json) {
    return ShareCandles(
      interval: json['interval'] as String? ?? '1D',
      from: DateTime.tryParse(json['from'] as String? ?? ''),
      to: DateTime.tryParse(json['to'] as String? ?? ''),
      snapshotCount: (json['snapshot_count'] as num?)?.toInt() ?? 0,
      candles: _parseItems(json['candles'], ShareCandle.fromJson),
    );
  }

  final String interval;
  final DateTime? from;
  final DateTime? to;
  final int snapshotCount;
  final List<ShareCandle> candles;

  bool get isEmpty => candles.isEmpty;
}

class ShareMarketSummary {
  const ShareMarketSummary({
    required this.price,
    required this.priceBasis,
    required this.change24hPercent,
    required this.change7dPercent,
    required this.change30dPercent,
    required this.high24h,
    required this.low24h,
    required this.volume24h,
    required this.allTimeHigh,
    required this.allTimeLow,
    required this.marketOpen,
    required this.offerPrice,
    this.lastPriceUpdate,
    this.asOf,
  });

  factory ShareMarketSummary.fromJson(Map<String, dynamic> json) {
    return ShareMarketSummary(
      price: (json['price'] ?? '0.00').toString(),
      priceBasis: json['price_basis'] as String? ?? 'offer',
      change24hPercent: _double(json['change_24h_percent']),
      change7dPercent: _double(json['change_7d_percent']),
      change30dPercent: _double(json['change_30d_percent']),
      high24h: (json['high_24h'] ?? '0.00').toString(),
      low24h: (json['low_24h'] ?? '0.00').toString(),
      volume24h: (json['volume_24h'] as num?)?.toInt() ?? 0,
      allTimeHigh: (json['all_time_high'] ?? '0.00').toString(),
      allTimeLow: (json['all_time_low'] ?? '0.00').toString(),
      marketOpen: json['market_open'] as bool? ?? true,
      offerPrice: (json['offer_price'] ?? '0.00').toString(),
      lastPriceUpdate: DateTime.tryParse(
        json['last_price_update'] as String? ?? '',
      ),
      asOf: DateTime.tryParse(json['as_of'] as String? ?? ''),
    );
  }

  final String price;
  final String priceBasis;
  final double change24hPercent;
  final double change7dPercent;
  final double change30dPercent;
  final String high24h;
  final String low24h;
  final int volume24h;
  final String allTimeHigh;
  final String allTimeLow;
  final bool marketOpen;
  final String offerPrice;
  final DateTime? lastPriceUpdate;
  final DateTime? asOf;

  bool get isUp => change24hPercent > 0;
  bool get isDown => change24hPercent < 0;
}

class ShareAbout {
  const ShareAbout({
    required this.name,
    required this.authorizedShares,
    required this.offeredShares,
    required this.soldShares,
    required this.circulatingShares,
    required this.availableShares,
    required this.pooledCash,
    required this.netOtherAssets,
    required this.totalNav,
    required this.offerPrice,
    required this.livePrice,
    required this.priceBasis,
    required this.marketOpen,
    this.lastPriceUpdate,
    this.lastUpdatedAt,
  });

  factory ShareAbout.fromJson(Map<String, dynamic> json) {
    return ShareAbout(
      name: json['name'] as String? ?? 'Maida SACCO share',
      authorizedShares: (json['authorized_shares'] as num?)?.toInt() ?? 0,
      offeredShares: (json['offered_shares'] as num?)?.toInt() ?? 0,
      soldShares: (json['sold_shares'] as num?)?.toInt() ?? 0,
      circulatingShares: (json['circulating_shares'] as num?)?.toInt() ?? 0,
      availableShares: (json['available_shares'] as num?)?.toInt() ?? 0,
      pooledCash: (json['pooled_cash'] ?? '0.00').toString(),
      netOtherAssets: (json['net_other_assets'] ?? '0.00').toString(),
      totalNav: (json['total_nav'] ?? '0.00').toString(),
      offerPrice: (json['offer_price'] ?? '0.00').toString(),
      livePrice: (json['live_price'] ?? '0.00').toString(),
      priceBasis: json['price_basis'] as String? ?? 'offer',
      lastPriceUpdate: DateTime.tryParse(
        json['last_price_update'] as String? ?? '',
      ),
      lastUpdatedAt: DateTime.tryParse(
        json['last_updated_at'] as String? ?? '',
      ),
      marketOpen: json['market_open'] as bool? ?? true,
    );
  }

  final String name;
  final int authorizedShares;
  final int offeredShares;
  final int soldShares;
  final int circulatingShares;
  final int availableShares;
  final String pooledCash;
  final String netOtherAssets;
  final String totalNav;
  final String offerPrice;
  final String livePrice;
  final String priceBasis;
  final bool marketOpen;
  final DateTime? lastPriceUpdate;
  final DateTime? lastUpdatedAt;
}

class ShareHoldingSummary {
  const ShareHoldingSummary({
    required this.shares,
    required this.currentValue,
    required this.livePrice,
    this.averageBuyPrice,
    this.asOf,
  });

  factory ShareHoldingSummary.fromJson(Map<String, dynamic> json) {
    return ShareHoldingSummary(
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      currentValue: (json['current_value'] ?? '0.00').toString(),
      averageBuyPrice: json['average_buy_price']?.toString(),
      livePrice: (json['live_price'] ?? '0.00').toString(),
      asOf: DateTime.tryParse(json['as_of'] as String? ?? ''),
    );
  }

  final int shares;
  final String currentValue;
  final String? averageBuyPrice;
  final String livePrice;
  final DateTime? asOf;
}

class TradeApprovalResult {
  const TradeApprovalResult({
    required this.requestId,
    required this.type,
    required this.status,
    required this.shares,
    required this.receiptNumber,
    required this.pricePerShare,
    required this.amount,
    this.paymentReference,
    this.shareLedgerId,
    this.cashLedgerId,
    this.version,
    this.completedAt,
    this.request,
  });

  factory TradeApprovalResult.fromJson(Map<String, dynamic> json) {
    final requestJson = json['request'];
    return TradeApprovalResult(
      requestId: (json['request_id'] ?? json['id'] ?? '').toString(),
      type: tradeTypeFromString(json['type'] as String?),
      status: tradeStatusFromString(json['status'] as String?),
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      receiptNumber: json['receipt_number'] as String? ?? '',
      pricePerShare: (json['price_per_share'] ?? '0.00').toString(),
      amount: (json['amount'] ?? '0.00').toString(),
      paymentReference: json['payment_reference'] as String?,
      shareLedgerId: json['share_ledger_id']?.toString(),
      cashLedgerId: json['cash_ledger_id']?.toString(),
      version: (json['version'] as num?)?.toInt(),
      completedAt: DateTime.tryParse(json['completed_at'] as String? ?? ''),
      request: requestJson is Map
          ? TradeRequest.fromJson(requestJson.cast<String, dynamic>())
          : null,
    );
  }

  final String requestId;
  final TradeType type;
  final TradeStatus status;
  final int shares;
  final String receiptNumber;
  final String pricePerShare;
  final String amount;
  final String? paymentReference;
  final String? shareLedgerId;
  final String? cashLedgerId;
  final int? version;
  final DateTime? completedAt;
  final TradeRequest? request;

  TradeRequest toReceiptRequest({
    String? memberName,
    String? memberNo,
    String? paymentReference,
  }) {
    return request ??
        TradeRequest(
          id: requestId,
          type: type,
          sharesRequested: shares,
          status: status == TradeStatus.unknown
              ? TradeStatus.completed
              : status,
          approvedPrice: pricePerShare,
          approvedAmount: amount,
          paymentReference: this.paymentReference ?? paymentReference,
          receiptNumber: receiptNumber,
          shareLedgerId: shareLedgerId,
          cashLedgerId: cashLedgerId,
          completedAt: completedAt,
          memberName: memberName,
          memberNo: memberNo,
        );
  }
}

double _double(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

Map<String, int> _parseCounts(Object? value) {
  if (value is Map) {
    return {
      for (final entry in value.entries)
        entry.key.toString(): (entry.value as num?)?.toInt() ?? 0,
    };
  }
  return const {};
}

List<T> _parseItems<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is List) {
    return value
        .whereType<Map>()
        .map((item) => parse(item.cast<String, dynamic>()))
        .toList();
  }
  return const [];
}
