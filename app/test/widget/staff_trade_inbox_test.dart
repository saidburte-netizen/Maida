import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/staff_trade_inbox_tab.dart';

import '../support/share_trade_test_support.dart';

MemberProfile _staff(String id, Set<StaffRole> roles) {
  return tradeTestProfile(
    id: id,
    fullName: 'Staff $id',
    memberNo: 'MD-$id',
    roles: roles,
  );
}

Future<void> _pumpInbox(
  WidgetTester tester,
  FakeShareTradeRepository repo,
  MemberProfile profile,
) async {
  await pumpTradeRouter(
    tester,
    initialLocation: '/staff',
    overrides: [
      shareTradeRepositoryProvider.overrideWithValue(repo),
      sharePriceEventsProvider.overrideWith((ref) => const Stream<int>.empty()),
      profileProvider.overrideWith((ref) async => profile),
    ],
    routes: [
      GoRoute(
        path: '/staff',
        builder: (context, state) =>
            const Scaffold(body: StaffShareRequestsTab()),
      ),
      GoRoute(
        path: '/market/requests/:id',
        builder: (context, state) =>
            Scaffold(body: Text('chat-${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/market/requests/:id/receipt',
        builder: (context, state) =>
            Scaffold(body: Text('receipt-${state.pathParameters['id']}')),
      ),
    ],
  );
}

Future<void> _confirmDialog(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('staff-trade-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('approves a buy request with a payment reference', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-admin');
    repo.addRequest(id: 'r1', shares: 5);
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-admin', {StaffRole.member, StaffRole.admin}),
    );

    expect(find.text('Share requests'), findsWidgets);
    expect(find.byKey(const Key('staff-trade-card-r1')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-take-r1')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-assign-r1')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-payment-r1')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-confirm-r1')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-reject-r1')), findsOneWidget);
    expect(
      find.byKey(const Key('staff-trade-reviewers-button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('staff-trade-approve-r1')));
    await tester.pumpAndSettle();
    expect(find.text('Approve share request'), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-text-field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('staff-trade-text-field')),
      'TXN-100',
    );
    await tester.tap(find.byKey(const Key('staff-trade-text-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('staff-trade-confirm')), findsOneWidget);
    await _confirmDialog(tester);

    expect(repo.approveCalls, 1);
    expect(repo.lastApproveRequestId, 'r1');
    expect(repo.lastApprovePaymentReference, 'TXN-100');
    expect(repo.lastApproveKey, isNotEmpty);
    expect(repo.requests.single.status, TradeStatus.completed);
    expect(repo.holding.shares, 17);
    expect(find.textContaining('Trade approved'), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-card-r1')), findsNothing);
    expect(find.text('No share requests in this filter.'), findsOneWidget);
  });

  testWidgets('approves using an existing payment reference', (tester) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-cashier');
    repo.addRequest(id: 'r1', shares: 2, paymentReference: 'PAY-EXISTING');
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-cashier', {StaffRole.member, StaffRole.cashier}),
    );

    expect(find.byKey(const Key('staff-trade-reviewers-button')), findsNothing);

    await tester.tap(find.byKey(const Key('staff-trade-approve-r1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('staff-trade-confirm')), findsOneWidget);
    await _confirmDialog(tester);

    expect(repo.approveCalls, 1);
    expect(repo.lastApprovePaymentReference, 'PAY-EXISTING');
    expect(repo.requests.single.status, TradeStatus.completed);
    expect(repo.holding.shares, 14);
  });

  testWidgets('second confirm records confirmer and disables own approval', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-admin')
      ..approvalLimit = 500;
    repo.addRequest(id: 'r1', shares: 4, paymentReference: 'PAY-4');
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-admin', {StaffRole.member, StaffRole.admin}),
    );

    await tester.tap(find.byKey(const Key('staff-trade-confirm-r1')));
    await tester.pumpAndSettle();
    await _confirmDialog(tester);

    expect(repo.requests.single.secondConfirmedBy, 'staff-admin');
    expect(find.text('Second confirmation recorded.'), findsWidgets);
    expect(find.byKey(const Key('staff-trade-confirm-r1')), findsNothing);

    final approveButton = tester.widget<FilledButton>(
      find.byKey(const Key('staff-trade-approve-r1')),
    );
    expect(approveButton.onPressed, isNull);
    expect(repo.approveCalls, 0);
  });

  testWidgets('a different reviewer can approve after second confirmation', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-2')
      ..approvalLimit = 500;
    repo.addRequest(
      id: 'r1',
      shares: 4,
      paymentReference: 'PAY-4',
      secondConfirmedBy: 'staff-admin',
    );
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-2', {StaffRole.member, StaffRole.cashier}),
    );

    final approveButton = tester.widget<FilledButton>(
      find.byKey(const Key('staff-trade-approve-r1')),
    );
    expect(approveButton.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('staff-trade-approve-r1')));
    await tester.pumpAndSettle();
    await _confirmDialog(tester);

    expect(repo.approveCalls, 1);
    expect(repo.requests.single.status, TradeStatus.completed);
  });

  testWidgets('shows second confirmation failure from the server', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-admin')
      ..approveError = const SecondConfirmationFailure();
    repo.addRequest(id: 'r1', shares: 2, paymentReference: 'PAY-1');
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-admin', {StaffRole.member, StaffRole.admin}),
    );

    await tester.tap(find.byKey(const Key('staff-trade-approve-r1')));
    await tester.pumpAndSettle();
    await _confirmDialog(tester);

    expect(repo.approveCalls, 1);
    expect(
      find.text('This approval needs a second staff confirmation.'),
      findsOneWidget,
    );
    expect(repo.requests.single.status, TradeStatus.open);
  });

  testWidgets('rejects a request with a required reason', (tester) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-admin');
    repo.addRequest(id: 'r1', shares: 3);
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-admin', {StaffRole.member, StaffRole.admin}),
    );

    await tester.tap(find.byKey(const Key('staff-trade-reject-r1')));
    await tester.pumpAndSettle();
    expect(find.text('Reject share request'), findsOneWidget);

    await tester.tap(find.byKey(const Key('staff-trade-text-submit')));
    await tester.pump();
    expect(find.text('This field is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('staff-trade-text-field')),
      'Proof missing',
    );
    await tester.tap(find.byKey(const Key('staff-trade-text-submit')));
    await tester.pumpAndSettle();
    await _confirmDialog(tester);

    expect(repo.lastRejectReason, 'Proof missing');
    expect(repo.requests.single.status, TradeStatus.rejected);
    expect(repo.requests.single.rejectionReason, 'Proof missing');
    expect(find.textContaining('Request rejected'), findsWidgets);
  });

  testWidgets('takes a request, filters inbox and sets a payment reference', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository(currentUserId: 'staff-admin');
    repo.addRequest(id: 'r1', shares: 3);
    repo.addRequest(id: 'r2', shares: 4, status: TradeStatus.completed);
    await _pumpInbox(
      tester,
      repo,
      _staff('staff-admin', {StaffRole.member, StaffRole.admin}),
    );

    expect(find.byKey(const Key('staff-trade-card-r1')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-card-r2')), findsNothing);

    await tester.tap(find.byKey(const Key('staff-trade-take-r1')));
    await tester.pumpAndSettle();
    expect(repo.takeCalls, 1);
    expect(repo.requests.first.status, TradeStatus.inReview);
    expect(find.byKey(const Key('staff-trade-card-r1')), findsNothing);

    await tester.tap(find.byKey(const Key('staff-trade-filter-in_review')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('staff-trade-card-r1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('staff-trade-payment-r1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('staff-trade-text-field')),
      'PAY-002',
    );
    await tester.tap(find.byKey(const Key('staff-trade-text-submit')));
    await tester.pumpAndSettle();
    expect(repo.lastPaymentReference, 'PAY-002');
    expect(repo.requests.first.paymentReference, 'PAY-002');
    expect(find.text('Payment reference saved.'), findsOneWidget);
    expect(find.text('Payment reference'), findsOneWidget);

    await tester.tap(find.byKey(const Key('staff-trade-filter-completed')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('staff-trade-card-r2')), findsOneWidget);
    expect(find.byKey(const Key('staff-trade-receipt-r2')), findsOneWidget);
  });

  testWidgets(
    'admin assigns an active reviewer and can toggle reviewer access',
    (tester) async {
      final repo = FakeShareTradeRepository(currentUserId: 'staff-admin');
      repo.addRequest(id: 'r1', shares: 3);
      repo.reviewers = const [
        TradeReviewer(
          userId: 'staff-3',
          displayName: 'Staff Three',
          email: 'three@example.test',
          roles: ['support'],
          active: true,
          reviewer: false,
        ),
        TradeReviewer(
          userId: 'staff-4',
          displayName: 'Former Staff',
          email: 'former@example.test',
          roles: ['support'],
          active: false,
          reviewer: true,
        ),
      ];
      await _pumpInbox(
        tester,
        repo,
        _staff('staff-admin', {StaffRole.member, StaffRole.admin}),
      );

      await tester.tap(find.byKey(const Key('staff-trade-assign-r1')));
      await tester.pumpAndSettle();
      expect(find.text('Staff Three'), findsOneWidget);
      expect(find.text('Former Staff'), findsNothing);

      await tester.tap(find.text('Staff Three'));
      await tester.pumpAndSettle();
      expect(repo.lastAssigneeId, 'staff-3');
      expect(repo.requests.single.assignedTo, 'staff-3');

      await tester.tap(find.byKey(const Key('staff-trade-reviewers-button')));
      await tester.pumpAndSettle();
      expect(find.text('Staff Three'), findsOneWidget);
      expect(find.text('Former Staff'), findsOneWidget);

      await tester.tap(find.text('Staff Three'));
      await tester.pumpAndSettle();
      expect(repo.reviewers.first.reviewer, isTrue);
      expect(find.text('Reviewer access updated.'), findsOneWidget);
    },
  );
}
