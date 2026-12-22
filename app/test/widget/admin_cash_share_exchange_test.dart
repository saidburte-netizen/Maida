import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/data/fake_staff_repository.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_share_exchange_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

const _members = <VerifiedMember>[
  VerifiedMember(
    id: '11111111-1111-1111-1111-111111111111',
    memberNo: 'M-001',
    fullName: 'Asha Tesfaye',
    phone: '0911111111',
    shares: 5,
  ),
  VerifiedMember(
    id: '22222222-2222-2222-2222-222222222222',
    memberNo: 'M-002',
    fullName: 'Bekele Alemu',
    phone: '0922222222',
    shares: 0,
  ),
];

SharePricing _pricing() => SharePricing(
  pooledCash: '0.00',
  netOtherAssets: '0.00',
  soldShares: 0,
  authorizedShares: 1000,
  availableShares: 1000,
  offerPrice: '100.00',
  computedPrice: '100.00',
  priceBasis: 'offer',
  asOf: DateTime.utc(2026, 12, 19),
);

ShareStateViewData _shareState({
  required int soldShares,
  required String pooledCash,
}) => ShareStateViewData(
  state: ShareState(
    version: 1,
    asOf: DateTime.utc(2026, 12, 19),
    currency: 'ETB',
    authorizedShares: 1000,
    soldShares: soldShares,
    remainingShares: 1000 - soldShares,
    offerPrice: '100.00',
    soldValue: '0.00',
    remainingValue: '100000.00',
    pooledCash: pooledCash,
    currentShareValue: '100.00',
    policyCode: 'nav_v1',
    policyVersion: 1,
  ),
  isStale: false,
  fetchedAt: DateTime.utc(2026, 12, 19),
);

const _pending = <PendingPurchaseRequest>[
  PendingPurchaseRequest(
    id: 'aaaaaaaa-0000-0000-0000-000000000001',
    shares: 2,
    memberId: '11111111-1111-1111-1111-111111111111',
    memberNo: 'M-001',
    fullName: 'Asha Tesfaye',
    pricePerShare: '100.00',
    amount: '200.00',
    createdAt: null,
  ),
];

Future<void> _pumpScreen(
  WidgetTester tester,
  FakeStaffRepository repo, {
  int initialIndex = 0,
  List<PendingPurchaseRequest> pending = const [],
  ShareStateViewData? shareState,
}) async {
  tester.view.physicalSize = const Size(900, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffRepositoryProvider.overrideWithValue(repo),
        verifiedMembersProvider.overrideWith((ref) async => _members),
        pendingRequestsProvider.overrideWith((ref) async => pending),
        sharePricingProvider.overrideWith((ref) async => _pricing()),
        if (shareState != null)
          shareStateControllerProvider.overrideWith(
            () => _FixedShareStateController(shareState),
          ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: AdminCashShareExchangeScreen(initialIndex: initialIndex),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _selectMember(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(const Key('exchange-member')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _quoteByAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byKey(const Key('exchange-amount')), amount);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows all three tabs and searches verified members', (
    tester,
  ) async {
    final repo = FakeStaffRepository()..verifiedMembers = _members;
    await _pumpScreen(tester, repo);

    expect(find.text('Add cash (sell shares)'), findsWidgets);
    expect(find.text('Withdraw cash (redeem shares)'), findsWidgets);
    expect(find.text('Pending member requests'), findsOneWidget);
    expect(find.text('Rounded down to whole shares'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('exchange-search')), 'M-001');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('exchange-member')));
    await tester.pumpAndSettle();
    expect(find.text('Asha Tesfaye (M-001)'), findsOneWidget);
    expect(find.text('Bekele Alemu (M-002)'), findsNothing);
  });

  testWidgets('debounces a quote and confirms cash in', (tester) async {
    final repo = FakeStaffRepository()..verifiedMembers = _members;
    await _pumpScreen(tester, repo);

    await _selectMember(tester, 'Asha Tesfaye (M-001)');
    await _quoteByAmount(tester, '250.75');

    expect(repo.quoteCalls, 1);
    expect(find.text('ETB 200.00'), findsWidgets);
    expect(find.text('ETB 50.75'), findsOneWidget);
    expect(find.text('Rounded down to whole shares'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('exchange-payment-ref')),
      'PAY-IN-1',
    );
    await tester.tap(find.byKey(const Key('exchange-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Confirm exchange'), findsOneWidget);
    expect(find.textContaining('Member: Asha Tesfaye (M-001)'), findsOneWidget);
    expect(find.textContaining('Shares: 2'), findsOneWidget);
    expect(find.textContaining('Amount: ETB 200.00'), findsOneWidget);
    expect(find.textContaining('Payment reference: PAY-IN-1'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();

    expect(repo.exchangeCalls, hasLength(1));
    expect(repo.exchangeCalls.single.kind, 'issue');
    expect(repo.exchangeCalls.single.memberId, _members.first.id);
    expect(repo.exchangeCalls.single.shares, 2);
    expect(repo.exchangeCalls.single.paymentRef, 'PAY-IN-1');
    expect(find.text('Issued 2 shares for ETB 200.00.'), findsOneWidget);
  });

  testWidgets('redeem retry reuses the same idempotency key', (tester) async {
    final repo = FakeStaffRepository()
      ..verifiedMembers = _members
      ..exchangeFailuresRemaining = 1
      ..exchangeError = Exception(
        'insufficient_cash: redemption needs 100.00 but pooled cash is 0.00',
      );
    await _pumpScreen(tester, repo, initialIndex: 1);

    await tester.tap(find.text('By shares'));
    await tester.pumpAndSettle();
    await _selectMember(tester, 'Asha Tesfaye (M-001) — 5 shares');
    await tester.enterText(find.byKey(const Key('exchange-shares')), '2');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('exchange-payment-ref')),
      'PAY-OUT-1',
    );

    Future<void> confirm() async {
      await tester.tap(find.byKey(const Key('exchange-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
    }

    await confirm();
    expect(
      find.text(
        'Not enough pooled cash for this redemption. Choose fewer shares.',
      ),
      findsOneWidget,
    );
    expect(repo.exchangeCalls, hasLength(1));

    await confirm();
    expect(repo.exchangeCalls, hasLength(2));
    expect(
      repo.exchangeCalls.first.idempotencyKey,
      repo.exchangeCalls.last.idempotencyKey,
    );
    expect(repo.exchangeCalls.last.kind, 'redeem');
    expect(find.text('Redeemed 2 shares for ETB 200.00.'), findsOneWidget);
  });

  testWidgets('pending tab shows the live price and amount due', (
    tester,
  ) async {
    final repo = FakeStaffRepository();
    await _pumpScreen(tester, repo, initialIndex: 2, pending: _pending);

    expect(find.text('Pending member requests'), findsOneWidget);
    expect(find.text('Live price: ETB 100.00'), findsOneWidget);
    expect(find.text('Asha Tesfaye (M-001)'), findsOneWidget);
    expect(find.text('Live price'), findsWidgets);
    expect(find.text('Amount due'), findsOneWidget);
    expect(find.text('ETB 200.00'), findsWidgets);
    expect(
      find.byKey(
        const Key('pending-cash-aaaaaaaa-0000-0000-0000-000000000001'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('pending-ref-aaaaaaaa-0000-0000-0000-000000000001')),
      findsOneWidget,
    );
  });

  testWidgets('confirms a pending request at the live amount', (tester) async {
    final repo = FakeStaffRepository();
    await _pumpScreen(tester, repo, initialIndex: 2, pending: _pending);

    await tester.enterText(
      find.byKey(const Key('pending-ref-aaaaaaaa-0000-0000-0000-000000000001')),
      'PAY-REQ-1',
    );
    await tester.tap(
      find.byKey(
        const Key('pending-confirm-aaaaaaaa-0000-0000-0000-000000000001'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Confirm share purchase'), findsOneWidget);
    expect(find.textContaining('Amount due: ETB 200.00'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Confirm'),
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.confirmCalls, 1);
    expect(repo.lastRequestId, _pending.first.id);
    expect(repo.lastCashReceived, '200.00');
    expect(repo.lastPaymentRef, 'PAY-REQ-1');
    expect(find.textContaining('Confirmed 2 shares'), findsOneWidget);
  });

  testWidgets('rejects a pending request with a reason', (tester) async {
    final repo = FakeStaffRepository();
    await _pumpScreen(tester, repo, initialIndex: 2, pending: _pending);

    await tester.tap(
      find.byKey(
        const Key('pending-reject-aaaaaaaa-0000-0000-0000-000000000001'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Duplicate request');
    await tester.tap(find.widgetWithText(FilledButton, 'Reject'));
    await tester.pumpAndSettle();

    expect(repo.rejectCalls, 1);
    expect(repo.lastRejectReason, 'Duplicate request');
  });

  testWidgets('clear test cash only appears for unbacked cash', (tester) async {
    final repo = FakeStaffRepository();
    await _pumpScreen(
      tester,
      repo,
      shareState: _shareState(soldShares: 0, pooledCash: '10.00'),
    );
    expect(find.byKey(const Key('clear-test-cash')), findsOneWidget);

    await tester.tap(find.byKey(const Key('clear-test-cash')));
    await tester.pumpAndSettle();
    expect(find.text('Clear test cash'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
    await tester.pumpAndSettle();

    expect(repo.clearCashCalls, 1);
    expect(repo.clearCashKeys, hasLength(1));
  });

  testWidgets('clear test cash is hidden once shares are sold', (tester) async {
    await _pumpScreen(
      tester,
      FakeStaffRepository(),
      shareState: _shareState(soldShares: 2, pooledCash: '200.00'),
    );
    expect(find.byKey(const Key('clear-test-cash')), findsNothing);
  });

  testWidgets('admin edits the share price with a reason', (tester) async {
    final repo = FakeStaffRepository();
    await _pumpScreen(
      tester,
      repo,
      shareState: _shareState(soldShares: 2, pooledCash: '200.00'),
    );

    await tester.tap(find.byKey(const Key('edit-share-price')));
    await tester.pumpAndSettle();
    expect(find.text('Current price: ETB 100.00'), findsOneWidget);
    expect(
      find.textContaining(
        'With shares sold, this adjusts net other assets so price = '
        '(pooled cash + net other assets) / shares sold.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('price-edit-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a positive price.'), findsOneWidget);
    expect(find.text('Reason is required.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('price-edit-target')), '125');
    await tester.enterText(
      find.byKey(const Key('price-edit-reason')),
      'Annual valuation review',
    );
    await tester.tap(find.byKey(const Key('price-edit-submit')));
    await tester.pumpAndSettle();

    expect(repo.priceEditCalls, 1);
    expect(repo.lastPriceTarget, '125');
    expect(repo.lastPriceReason, 'Annual valuation review');
    expect(repo.priceEditKeys, hasLength(1));
    expect(find.text('Share price updated'), findsOneWidget);
    expect(find.textContaining('Previous price: ETB 100.00'), findsOneWidget);
    expect(find.textContaining('New price: ETB 125.00'), findsOneWidget);
  });

  testWidgets('price edit failure shows the server validation message', (
    tester,
  ) async {
    final repo = FakeStaffRepository()
      ..priceEditError = PostgrestException(
        message: 'validation_failed: price must be positive',
      );
    await _pumpScreen(
      tester,
      repo,
      shareState: _shareState(soldShares: 2, pooledCash: '200.00'),
    );

    await tester.tap(find.byKey(const Key('edit-share-price')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('price-edit-target')), '125');
    await tester.enterText(
      find.byKey(const Key('price-edit-reason')),
      'Annual valuation review',
    );
    await tester.tap(find.byKey(const Key('price-edit-submit')));
    await tester.pumpAndSettle();

    expect(repo.priceEditCalls, 1);
    expect(find.text('price must be positive'), findsOneWidget);
  });

  test('exchange errors map to plain language', () {
    expect(
      exchangeErrorText(Exception('not_verified: holder must be verified')),
      'Choose a verified member.',
    );
    expect(
      exchangeErrorText(
        Exception(
          'insufficient_remaining_shares: requested 9 but only 2 remain',
        ),
      ),
      'Not enough shares remain authorized. Choose fewer shares.',
    );
    expect(
      exchangeErrorText(
        PostgrestException(
          message: 'validation_failed: member holds 2 shares but 5 requested',
        ),
      ),
      'The member holds only 2 shares. Choose fewer shares.',
    );
    expect(
      exchangeErrorText(
        Exception(
          'validation_failed: pooled cash is 10.00 with no shares sold; '
          'clear it first',
        ),
      ),
      'Clear pooled cash before issuing shares when no shares have been sold.',
    );
    expect(
      exchangeErrorText(
        Exception(
          'insufficient_cash: cash received 200.00 is less than amount due 300.00',
        ),
      ),
      'Cash received is less than the amount due.',
    );
    expect(
      exchangeErrorText(
        Exception(
          'validation_failed: cash received 301.00 exceeds amount due 300.00',
        ),
      ),
      'Cash received must match the amount due.',
    );
    expect(
      exchangeErrorText(
        Exception(
          'validation_failed: shares are already sold; cash is backed by members',
        ),
      ),
      'Cash cannot be cleared after shares have been sold.',
    );
  });
}

class _FixedShareStateController extends ShareStateController {
  _FixedShareStateController(this._value);

  final ShareStateViewData _value;

  @override
  Future<ShareStateViewData> build() async => _value;
}
