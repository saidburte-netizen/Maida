import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/my_trade_requests_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/trade_receipt_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/trade_request_chat_screen.dart';

import '../support/share_trade_test_support.dart';

List<Override> _overrides(FakeShareTradeRepository repo) {
  return [
    shareTradeRepositoryProvider.overrideWithValue(repo),
    sharePriceEventsProvider.overrideWith((ref) => const Stream<int>.empty()),
    profileProvider.overrideWith((ref) async => tradeTestProfile()),
  ];
}

Future<void> _pumpRouter(
  WidgetTester tester,
  FakeShareTradeRepository repo,
  String initialLocation,
) async {
  await pumpTradeRouter(
    tester,
    initialLocation: initialLocation,
    overrides: _overrides(repo),
    routes: [
      GoRoute(
        path: '/market/requests',
        builder: (context, state) => const MyTradeRequestsScreen(),
      ),
      GoRoute(
        path: '/market/request/:type',
        builder: (context, state) =>
            Scaffold(body: Text('new-${state.pathParameters['type']}')),
      ),
      GoRoute(
        path: '/market/requests/:id',
        builder: (context, state) =>
            TradeRequestChatScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/market/requests/:id/receipt',
        builder: (context, state) =>
            TradeReceiptScreen(requestId: state.pathParameters['id']!),
      ),
    ],
  );
}

void main() {
  group('MyTradeRequestsScreen', () {
    testWidgets('lists requests, filters by status and opens a new buy', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', shares: 5, status: TradeStatus.open);
      repo.addRequest(
        id: 'r2',
        type: TradeType.sell,
        shares: 7,
        status: TradeStatus.completed,
      );
      await _pumpRouter(tester, repo, '/market/requests');

      expect(find.text('My requests'), findsOneWidget);
      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('Open (1)'), findsOneWidget);
      expect(find.text('Completed (1)'), findsOneWidget);
      expect(find.text('Buy · 5 shares'), findsOneWidget);
      expect(find.text('Sell · 7 shares'), findsOneWidget);

      await tester.tap(find.byKey(const Key('my-requests-filter-completed')));
      await tester.pumpAndSettle();
      expect(find.text('Sell · 7 shares'), findsOneWidget);
      expect(find.text('Buy · 5 shares'), findsNothing);

      await tester.tap(find.byKey(const Key('my-requests-new-buy')));
      await tester.pumpAndSettle();
      expect(find.text('new-buy'), findsOneWidget);
    });

    testWidgets('shows empty state with no requests', (tester) async {
      final repo = FakeShareTradeRepository();
      await _pumpRouter(tester, repo, '/market/requests');
      expect(find.text('You have no share requests yet.'), findsOneWidget);
    });
  });

  group('TradeRequestChatScreen', () {
    testWidgets('shows system message and sends a member message', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', shares: 5);
      await _pumpRouter(tester, repo, '/market/requests/r1');

      expect(find.text('Request chat'), findsOneWidget);
      expect(
        find.text('Waiting for SACCO staff to review this request.'),
        findsOneWidget,
      );
      expect(
        find.text('Request created for 5 shares at quoted price ETB 150.00.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('chat-cancel-request')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('chat-message-input')),
        'Hello staff',
      );
      await tester.tap(find.byKey(const Key('chat-send-button')));
      await tester.pumpAndSettle();

      expect(repo.sendCalls, 1);
      expect(repo.lastMessageBody, 'Hello staff');
      expect(find.text('Hello staff'), findsOneWidget);
    });

    testWidgets('receives a staff reply from the realtime stream', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', shares: 5);
      await _pumpRouter(tester, repo, '/market/requests/r1');
      expect(find.text('Please send a payment screenshot.'), findsNothing);

      repo.addMessage(
        TradeMessage(
          id: 'm-staff',
          requestId: 'r1',
          senderId: 'staff-1',
          senderRole: 'staff',
          senderName: 'Staff One',
          body: 'Please send a payment screenshot.',
          createdAt: DateTime.utc(2026, 12, 27, 9, 15),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Please send a payment screenshot.'), findsOneWidget);
      expect(find.text('Staff One'), findsOneWidget);
      expect(repo.requests.single.unreadCount, 0);
    });

    testWidgets('cancels an open request after confirming', (tester) async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', shares: 5);
      await _pumpRouter(tester, repo, '/market/requests/r1');

      await tester.tap(find.byKey(const Key('chat-cancel-request')));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this request?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-cancel-request')));
      await tester.pumpAndSettle();

      expect(repo.cancelCalls, 1);
      expect(repo.requests.single.status, TradeStatus.cancelled);
      expect(find.text('This request was cancelled.'), findsOneWidget);
      expect(
        find.text('This request is closed. Chat is read-only.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('chat-message-input')), findsNothing);
      expect(find.byKey(const Key('chat-cancel-request')), findsNothing);
    });

    testWidgets('completed request is read-only and links to the receipt', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', shares: 5);
      repo.requests[0] = repo.requests[0].copyWith(
        status: TradeStatus.completed,
        receiptNumber: 'SHR-20261227-R1',
      );
      await _pumpRouter(tester, repo, '/market/requests/r1');

      expect(
        find.text('Completed at the final approval price.'),
        findsOneWidget,
      );
      expect(
        find.text('This request is closed. Chat is read-only.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('chat-message-input')), findsNothing);
      expect(find.byKey(const Key('chat-view-receipt')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-view-receipt')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trade-receipt-card')), findsOneWidget);
    });
  });

  group('TradeReceiptScreen', () {
    testWidgets('renders all receipt fields for a completed request', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      repo.requests = [
        TradeRequest(
          id: 'r1',
          type: TradeType.buy,
          sharesRequested: 3,
          status: TradeStatus.completed,
          memberId: 'member-1',
          memberName: 'Test Member',
          memberNo: 'MD-000001',
          quotedPrice: '150.00',
          approvedPrice: '155.00',
          approvedAmount: '465.00',
          paymentReference: 'PAY-REF-1',
          receiptNumber: 'SHR-20261227-REQ1',
          shareLedgerId: 'share-1',
          cashLedgerId: 'cash-1',
          completedAt: DateTime.utc(2026, 12, 27, 10),
        ),
      ];
      await pumpTradeApp(
        tester,
        overrides: _overrides(repo),
        home: const TradeReceiptScreen(requestId: 'r1'),
      );

      expect(find.text('Receipt'), findsOneWidget);
      expect(find.byKey(const Key('trade-receipt-card')), findsOneWidget);
      expect(find.byKey(const Key('receipt-number')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('receipt-number'))).data,
        'SHR-20261227-REQ1',
      );
      expect(find.text('Test Member · MD-000001'), findsOneWidget);
      expect(find.text('Buy'), findsWidgets);
      expect(find.text('3'), findsWidgets);
      expect(find.text('ETB 155.00'), findsOneWidget);
      expect(find.text('ETB 465.00'), findsOneWidget);
      expect(find.text('PAY-REF-1'), findsOneWidget);
      expect(find.text('share-1'), findsOneWidget);
      expect(find.text('cash-1'), findsOneWidget);
      expect(find.text('SACCO staff'), findsOneWidget);
      expect(find.byKey(const Key('receipt-download')), findsOneWidget);
    });

    testWidgets('shows not-completed notice when request is still open', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      repo.addRequest(id: 'r1', shares: 2);
      await pumpTradeApp(
        tester,
        overrides: _overrides(repo),
        home: const TradeReceiptScreen(requestId: 'r1'),
      );
      expect(
        find.text('Completed at the final approval price.'),
        findsOneWidget,
      );
    });
  });
}
