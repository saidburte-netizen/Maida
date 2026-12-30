import 'package:flutter_test/flutter_test.dart';
import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';

TradeRequest _request({
  String id = 'req-1',
  TradeType type = TradeType.buy,
  TradeStatus status = TradeStatus.open,
  int unread = 0,
}) {
  return TradeRequest(
    id: id,
    type: type,
    sharesRequested: 5,
    status: status,
    memberId: 'member-1',
    memberName: 'Test Member',
    quotedPrice: '150.00',
    amount: '750.00',
    createdAt: DateTime.utc(2026, 12, 27, 8),
    unreadCount: unread,
  );
}

void main() {
  group('trade enums', () {
    test('parse and serialise trade types', () {
      expect(tradeTypeFromString('sell'), TradeType.sell);
      expect(tradeTypeFromString('buy'), TradeType.buy);
      expect(tradeTypeFromString(null), TradeType.buy);
      expect(tradeTypeValue(TradeType.sell), 'sell');
      expect(tradeTypeValue(TradeType.buy), 'buy');
    });

    test('parse and serialise statuses including legacy confirmed', () {
      expect(tradeStatusFromString('open'), TradeStatus.open);
      expect(tradeStatusFromString('in_review'), TradeStatus.inReview);
      expect(tradeStatusFromString('approved'), TradeStatus.approved);
      expect(tradeStatusFromString('completed'), TradeStatus.completed);
      expect(tradeStatusFromString('confirmed'), TradeStatus.completed);
      expect(tradeStatusFromString('rejected'), TradeStatus.rejected);
      expect(tradeStatusFromString('cancelled'), TradeStatus.cancelled);
      expect(tradeStatusFromString('weird'), TradeStatus.unknown);
      for (final status in [
        TradeStatus.open,
        TradeStatus.inReview,
        TradeStatus.approved,
        TradeStatus.completed,
        TradeStatus.rejected,
        TradeStatus.cancelled,
        TradeStatus.unknown,
      ]) {
        expect(tradeStatusFromString(tradeStatusValue(status)), status);
      }
    });
  });

  group('TradeRequest', () {
    test('fromJson reads trade fields and falls back to legacy fields', () {
      final request = TradeRequest.fromJson({
        'id': 'req-42',
        'kind': 'redemption',
        'shares': 4,
        'price_per_share': '151.25',
        'amount': '605.00',
        'status': 'in_review',
        'assigned_to': 'staff-1',
        'assigned_name': 'Staff One',
        'payment_reference': 'PAY-9',
        'created_at': '2026-12-27T08:00:00Z',
        'unread_count': 2,
      });
      expect(request.id, 'req-42');
      expect(request.type, TradeType.sell);
      expect(request.sharesRequested, 4);
      expect(request.status, TradeStatus.inReview);
      expect(request.quotedPrice, '151.25');
      expect(request.pricePerShare, '151.25');
      expect(request.finalPrice, '151.25');
      expect(request.finalAmount, '605.00');
      expect(request.assignedTo, 'staff-1');
      expect(request.assignedName, 'Staff One');
      expect(request.paymentReference, 'PAY-9');
      expect(request.createdAt, DateTime.utc(2026, 12, 27, 8));
      expect(request.unreadCount, 2);
      expect(request.hasSecondConfirmation, isFalse);
    });

    test('explicit type overrides legacy kind and approved price wins', () {
      final request = TradeRequest.fromJson({
        'id': 'req-1',
        'kind': 'redemption',
        'type': 'buy',
        'shares_requested': 3,
        'quoted_price': '150.00',
        'approved_price': '155.00',
        'approved_amount': '465.00',
        'status': 'completed',
        'second_confirmed_by': 'staff-2',
        'receipt_number': 'SHR-20261227-REQ1',
        'completed_at': '2026-12-27T10:00:00Z',
      });
      expect(request.type, TradeType.buy);
      expect(request.sharesRequested, 3);
      expect(request.finalPrice, '155.00');
      expect(request.finalAmount, '465.00');
      expect(request.status, TradeStatus.completed);
      expect(request.isTerminal, isTrue);
      expect(request.isActive, isFalse);
      expect(request.hasSecondConfirmation, isTrue);
      expect(request.receiptNumber, 'SHR-20261227-REQ1');
      expect(request.completedAt, DateTime.utc(2026, 12, 27, 10));
    });

    test('active and terminal flags cover every status', () {
      expect(_request(status: TradeStatus.open).isActive, isTrue);
      expect(_request(status: TradeStatus.inReview).isActive, isTrue);
      expect(_request(status: TradeStatus.approved).isActive, isTrue);
      expect(_request(status: TradeStatus.completed).isTerminal, isTrue);
      expect(_request(status: TradeStatus.rejected).isTerminal, isTrue);
      expect(_request(status: TradeStatus.cancelled).isTerminal, isTrue);
      expect(_request(status: TradeStatus.unknown).isActive, isFalse);
      expect(_request(status: TradeStatus.unknown).isTerminal, isFalse);
    });

    test('copyWith updates only supplied fields', () {
      final original = _request();
      final next = original.copyWith(
        status: TradeStatus.inReview,
        assignedTo: 'staff-1',
        paymentReference: 'PAY-1',
        unreadCount: 3,
      );
      expect(next.status, TradeStatus.inReview);
      expect(next.assignedTo, 'staff-1');
      expect(next.paymentReference, 'PAY-1');
      expect(next.unreadCount, 3);
      expect(next.id, original.id);
      expect(next.sharesRequested, original.sharesRequested);
      expect(next.createdAt, original.createdAt);
    });
  });

  group('list and response parsing', () {
    test('TradeRequestList parses object payload with counts', () {
      final list = TradeRequestList.fromJson({
        'items': [
          {'id': 'a', 'type': 'buy', 'shares_requested': 1, 'status': 'open'},
        ],
        'counts': {'open': 2, 'completed': 1},
        'total': 3,
      });
      expect(list.items, hasLength(1));
      expect(list.items.single.id, 'a');
      expect(list.counts['open'], 2);
      expect(list.total, 3);
    });

    test('TradeRequestList accepts a bare list response', () {
      final list = TradeRequestList.fromResponse([
        {'id': 'a', 'type': 'sell', 'shares_requested': 2, 'status': 'open'},
      ]);
      expect(list.items.single.type, TradeType.sell);
      expect(list.total, 1);
      expect(list.counts, isEmpty);
    });

    test('TradeInbox parses unread total and filter', () {
      final inbox = TradeInbox.fromJson({
        'items': [
          {
            'id': 'a',
            'type': 'buy',
            'shares_requested': 1,
            'status': 'open',
            'unread_count': 4,
          },
        ],
        'counts': {'open': 1},
        'unread_total': 4,
        'filter': 'open',
        'total': 1,
      });
      expect(inbox.unreadTotal, 4);
      expect(inbox.items.single.unreadCount, 4);
      expect(inbox.filter, 'open');
      expect(inbox.counts['open'], 1);
    });

    test('TradeMessage parses sender role and attachment flags', () {
      final message = TradeMessage.fromJson({
        'id': 'm1',
        'request_id': 'r1',
        'sender_id': 'staff-1',
        'sender_role': 'staff',
        'sender_name': 'Staff One',
        'body': 'Here is the proof',
        'attachment_path': 'r1/proof.png',
        'created_at': '2026-12-27T09:00:00Z',
        'read_at': '2026-12-27T09:01:00Z',
      });
      expect(message.isStaff, isTrue);
      expect(message.hasAttachment, isTrue);
      expect(message.senderName, 'Staff One');
      expect(message.createdAt, DateTime.utc(2026, 12, 27, 9));
      expect(message.readAt, DateTime.utc(2026, 12, 27, 9, 1));

      final plain = TradeMessage.fromJson({
        'id': 'm2',
        'request_id': 'r1',
        'sender_id': 'member-1',
        'body': 'Hello',
      });
      expect(plain.senderRole, 'member');
      expect(plain.isStaff, isFalse);
      expect(plain.hasAttachment, isFalse);
    });

    test('TradeReviewer parses roles and defaults', () {
      final reviewer = TradeReviewer.fromJson({
        'user_id': 'staff-1',
        'display_name': 'Staff One',
        'email': 'staff@example.test',
        'roles': ['admin', 'cashier'],
        'active': false,
        'reviewer': true,
      });
      expect(reviewer.userId, 'staff-1');
      expect(reviewer.roles, ['admin', 'cashier']);
      expect(reviewer.active, isFalse);
      expect(reviewer.reviewer, isTrue);
    });
  });

  group('market models', () {
    test('ShareCandles parses candles and bucket fallback time', () {
      final candles = ShareCandles.fromJson({
        'interval': '1h',
        'from': '2026-12-27T00:00:00Z',
        'to': '2026-12-27T05:00:00Z',
        'snapshot_count': 3,
        'candles': [
          {
            'bucket': '2026-12-27T01:00:00Z',
            'open': '150.00',
            'high': '152.00',
            'low': '149.00',
            'close': '151.50',
            'volume': 7,
          },
          {
            'time': '2026-12-27T02:00:00Z',
            'open': '151.50',
            'high': '151.50',
            'low': '151.50',
            'close': '151.50',
            'volume': 0,
          },
        ],
      });
      expect(candles.interval, '1h');
      expect(candles.snapshotCount, 3);
      expect(candles.isEmpty, isFalse);
      expect(candles.candles.first.time, DateTime.utc(2026, 12, 27, 1));
      expect(candles.candles.first.isBullish, isTrue);
      expect(candles.candles.first.openValue, 150);
      expect(candles.candles.last.volume, 0);
      expect(candles.candles.last.isBullish, isTrue);
    });

    test('ShareMarketSummary parses percentages and direction flags', () {
      final summary = ShareMarketSummary.fromJson({
        'price': '150.00',
        'price_basis': 'computed',
        'change_24h_percent': -1.25,
        'change_7d_percent': '5.5',
        'change_30d_percent': null,
        'high_24h': '155.00',
        'low_24h': '145.00',
        'volume_24h': 12,
        'all_time_high': '160.00',
        'all_time_low': '100.00',
        'market_open': false,
        'offer_price': '100.00',
        'last_price_update': '2026-12-27T09:00:00Z',
      });
      expect(summary.price, '150.00');
      expect(summary.change24hPercent, -1.25);
      expect(summary.change7dPercent, 5.5);
      expect(summary.change30dPercent, 0);
      expect(summary.isDown, isTrue);
      expect(summary.isUp, isFalse);
      expect(summary.marketOpen, isFalse);
      expect(summary.volume24h, 12);
      expect(summary.lastPriceUpdate, DateTime.utc(2026, 12, 27, 9));
    });

    test('ShareAbout parses totals and defaults', () {
      final about = ShareAbout.fromJson({
        'name': 'Maida SACCO share',
        'authorized_shares': 1000,
        'offered_shares': 900,
        'sold_shares': 240,
        'circulating_shares': 240,
        'available_shares': 660,
        'pooled_cash': '36000.00',
        'net_other_assets': '100.00',
        'total_nav': '36100.00',
        'offer_price': '100.00',
        'live_price': '150.42',
        'price_basis': 'computed',
        'market_open': true,
      });
      expect(about.name, 'Maida SACCO share');
      expect(about.authorizedShares, 1000);
      expect(about.availableShares, 660);
      expect(about.pooledCash, '36000.00');
      expect(about.totalNav, '36100.00');
      expect(about.livePrice, '150.42');
      expect(about.priceBasis, 'computed');

      final empty = ShareAbout.fromJson(const {});
      expect(empty.name, 'Maida SACCO share');
      expect(empty.authorizedShares, 0);
      expect(empty.livePrice, '0.00');
    });

    test('ShareHoldingSummary parses and allows missing average price', () {
      final holding = ShareHoldingSummary.fromJson({
        'shares': 12,
        'current_value': '1800.00',
        'average_buy_price': '125.00',
        'live_price': '150.00',
        'as_of': '2026-12-27T09:00:00Z',
      });
      expect(holding.shares, 12);
      expect(holding.currentValue, '1800.00');
      expect(holding.averageBuyPrice, '125.00');
      expect(holding.livePrice, '150.00');

      expect(ShareHoldingSummary.fromJson(const {}).averageBuyPrice, isNull);
    });
  });

  group('TradeApprovalResult', () {
    test('fromJson keeps nested request and receipt fallback', () {
      final result = TradeApprovalResult.fromJson({
        'request_id': 'req-9',
        'type': 'sell',
        'status': 'completed',
        'shares': 2,
        'receipt_number': 'SHR-20261227-REQ9',
        'price_per_share': '151.00',
        'amount': '302.00',
        'payment_reference': 'SALE-REQ9',
        'share_ledger_id': 'sl-1',
        'cash_ledger_id': 'cl-1',
        'version': 2,
        'completed_at': '2026-12-27T10:00:00Z',
        'request': {
          'id': 'req-9',
          'type': 'sell',
          'shares_requested': 2,
          'status': 'completed',
          'receipt_number': 'SHR-20261227-REQ9',
          'approved_price': '151.00',
          'approved_amount': '302.00',
        },
      });
      expect(result.type, TradeType.sell);
      expect(result.status, TradeStatus.completed);
      expect(result.receiptNumber, 'SHR-20261227-REQ9');
      expect(result.shareLedgerId, 'sl-1');
      expect(result.request?.id, 'req-9');
      expect(result.toReceiptRequest().sharesRequested, 2);

      final bare = TradeApprovalResult.fromJson({
        'request_id': 'req-10',
        'type': 'buy',
        'status': 'completed',
        'shares': 1,
        'receipt_number': 'SHR-1',
        'price_per_share': '150.00',
        'amount': '150.00',
        'completed_at': '2026-12-27T10:00:00Z',
      });
      final receipt = bare.toReceiptRequest(
        memberName: 'Member One',
        memberNo: 'MD-1',
        paymentReference: 'PAY-1',
      );
      expect(receipt.status, TradeStatus.completed);
      expect(receipt.memberName, 'Member One');
      expect(receipt.memberNo, 'MD-1');
      expect(receipt.paymentReference, 'PAY-1');
      expect(receipt.finalAmount, '150.00');
    });
  });

  group('FakeShareTradeRepository', () {
    test('creates buy/sell requests and enforces market switch', () async {
      final repo = FakeShareTradeRepository();
      final created = await repo.createRequest(
        type: 'buy',
        shares: 3,
        idempotencyKey: 'key-1',
      );
      expect(created.type, TradeType.buy);
      expect(created.sharesRequested, 3);
      expect(created.status, TradeStatus.open);
      expect(repo.createCalls, 1);
      expect(repo.lastCreateKey, 'key-1');
      expect(repo.messages[created.id]?.first.isSystem, isTrue);

      repo.marketClosed = true;
      await expectLater(
        repo.createRequest(type: 'sell', shares: 1, idempotencyKey: 'key-2'),
        throwsA(isA<MarketClosedFailure>()),
      );
    });

    test('lists member requests with status counts and filters', () async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', status: TradeStatus.open);
      repo.addRequest(
        id: 'r2',
        type: TradeType.sell,
        status: TradeStatus.completed,
      );
      repo.addRequest(id: 'r3', memberId: 'other', status: TradeStatus.open);

      final all = await repo.listMyRequests();
      expect(all.items.map((r) => r.id), ['r1', 'r2']);
      expect(all.counts['open'], 1);
      expect(all.counts['completed'], 1);

      final open = await repo.listMyRequests(status: 'open');
      expect(open.items.single.id, 'r1');
    });

    test('chat messages mark read and update unread counts', () async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', unread: 1);
      repo.addMessage(
        TradeMessage(
          id: 'm1',
          requestId: 'r1',
          senderId: 'staff-1',
          senderRole: 'staff',
          body: 'Please share proof',
          createdAt: DateTime.utc(2026, 12, 27, 9),
        ),
      );
      expect(repo.requests.single.unreadCount, 2);

      final listed = await repo.listMessages('r1');
      expect(listed.items, hasLength(2));
      expect(listed.unreadCount, 1);
      expect(repo.requests.single.unreadCount, 0);
      expect(listed.items.last.readAt, isNotNull);
    });

    test('approval executes buy and sell side effects on holding', () async {
      final repo = FakeShareTradeRepository()..currentUserId = 'staff-1';
      repo.addRequest(id: 'r-buy', shares: 2, paymentReference: 'PAY-1');
      repo.addRequest(id: 'r-sell', type: TradeType.sell, shares: 5);

      final buy = await repo.approveRequest(
        requestId: 'r-buy',
        idempotencyKey: 'k1',
      );
      expect(buy.status, TradeStatus.completed);
      expect(buy.receiptNumber, contains('r-buy'));
      expect(repo.holding.shares, 14);
      expect(repo.holding.currentValue, '2100.00');

      final sell = await repo.approveRequest(
        requestId: 'r-sell',
        idempotencyKey: 'k2',
      );
      expect(sell.status, TradeStatus.completed);
      expect(repo.holding.shares, 9);
      expect(repo.holding.currentValue, '1350.00');
      expect(repo.messages['r-sell']!.last.body, contains('Receipt'));
    });

    test(
      'buy approval requires payment reference and second confirmation',
      () async {
        final repo = FakeShareTradeRepository();
        repo.addRequest(id: 'r1', shares: 2);
        await expectLater(
          repo.approveRequest(requestId: 'r1', idempotencyKey: 'k1'),
          throwsA(isA<ValidationFailure>()),
        );
        expect(repo.requests.single.status, TradeStatus.open);

        repo.approvalLimit = 100;
        await expectLater(
          repo.approveRequest(
            requestId: 'r1',
            idempotencyKey: 'k2',
            paymentReference: 'PAY-1',
          ),
          throwsA(isA<SecondConfirmationFailure>()),
        );
        final confirmed = await repo.confirmApproval('r1');
        expect(confirmed.secondConfirmedBy, repo.currentUserId);
        await expectLater(
          repo.approveRequest(
            requestId: 'r1',
            idempotencyKey: 'k3',
            paymentReference: 'PAY-1',
          ),
          throwsA(isA<SecondConfirmationFailure>()),
        );

        // A different reviewer can finish the approval.
        repo.currentUserId = 'staff-2';
        final approved = await repo.approveRequest(
          requestId: 'r1',
          idempotencyKey: 'k4',
          paymentReference: 'PAY-1',
        );
        expect(approved.status, TradeStatus.completed);
        expect(repo.holding.shares, 14);
      },
    );

    test('reject, cancel and closed-chat guards', () async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1');
      repo.addRequest(id: 'r2');
      final rejected = await repo.rejectRequest(
        requestId: 'r1',
        reason: 'Proof missing',
      );
      expect(rejected.status, TradeStatus.rejected);
      expect(rejected.rejectionReason, 'Proof missing');
      expect(repo.messages['r1']!.last.isSystem, isTrue);

      final cancelled = await repo.cancelRequest('r2');
      expect(cancelled.status, TradeStatus.cancelled);
      await expectLater(
        repo.cancelRequest('r2'),
        throwsA(isA<ConflictFailure>()),
      );
      await expectLater(
        repo.sendMessage('r1', body: 'hello'),
        throwsA(isA<ConflictFailure>()),
      );
    });

    test('inbox filters, unread totals and reviewer assignment', () async {
      final repo = FakeShareTradeRepository()..currentUserId = 'staff-1';
      repo.addRequest(id: 'r1', status: TradeStatus.open);
      repo.addRequest(
        id: 'r2',
        status: TradeStatus.inReview,
        assignedTo: 'staff-1',
      );
      repo.addRequest(id: 'r3', status: TradeStatus.completed);
      repo.addMessage(
        TradeMessage(
          id: 'm1',
          requestId: 'r1',
          senderId: 'member-1',
          senderRole: 'member',
          body: 'Any update?',
        ),
      );

      final open = await repo.listInbox(filter: 'open');
      expect(open.items.map((r) => r.id), ['r1']);
      expect(open.unreadTotal, 1);
      expect(open.counts['completed'], 1);

      final mine = await repo.listInbox(filter: 'mine');
      expect(mine.items.single.id, 'r2');

      final completed = await repo.listInbox(filter: 'completed');
      expect(completed.items.single.id, 'r3');

      repo.reviewers = const [
        TradeReviewer(
          userId: 'staff-2',
          displayName: 'Staff Two',
          email: 'two@example.test',
          roles: ['cashier'],
          active: true,
          reviewer: false,
        ),
      ];
      final assigned = await repo.assignRequest(
        requestId: 'r1',
        assigneeId: 'staff-2',
      );
      expect(assigned.assignedTo, 'staff-2');
      expect(assigned.assignedName, 'Staff Two');
      expect(assigned.status, TradeStatus.inReview);

      final reviewers = await repo.listReviewers();
      expect(reviewers.single.displayName, 'Staff Two');
    });
  });
}
