import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/settings/presentation/account_deletion_providers.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/staff/data/fake_staff_repository.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';
import 'package:maida_sacco/features/staff/presentation/staff_screen.dart';

void main() {
  final state = ShareState(
    version: 1,
    asOf: DateTime.utc(2026, 1, 1),
    currency: 'ETB',
    authorizedShares: 1000,
    soldShares: 240,
    remainingShares: 760,
    offerPrice: '100.00',
    soldValue: '24000.00',
    remainingValue: '76000.00',
    pooledCash: '24000.00',
    currentShareValue: '100.00',
    policyCode: 'nav_v1',
    policyVersion: 1,
  );

  MemberProfile profile(String role) => MemberProfile(
    id: 'staff-$role',
    memberNo: 'MD-STAF',
    fullName: 'Test ${role.replaceAll('_', ' ')}',
    status: MemberStatus.verified,
    roles: {StaffRole.member, if (role.isNotEmpty) _parseRole(role)},
  );

  Future<FakeStaffRepository> pump(
    WidgetTester tester, {
    required MemberProfile user,
    FakeStaffRepository? repository,
    List<KycReviewItem> kyc = const [],
  }) async {
    final repo = repository ?? FakeStaffRepository();
    final tradeRepo = FakeShareTradeRepository(currentUserId: user.id);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async => user),
          sharePriceEventsProvider.overrideWith(
            (ref) => const Stream<int>.empty(),
          ),
          shareTradeRepositoryProvider.overrideWithValue(tradeRepo),
          staffRepositoryProvider.overrideWithValue(repo),
          isOfflineProvider.overrideWithValue(false),
          shareStateControllerProvider.overrideWith(
            () => _FixedShareStateController(
              ShareStateViewData(
                state: state,
                isStale: false,
                fetchedAt: DateTime.utc(2026, 1, 1),
              ),
            ),
          ),
          balanceCheckProvider.overrideWith((ref) async => const []),
          pendingRequestsProvider.overrideWith((ref) async => repo.pending),
          kycReviewQueueProvider.overrideWith((ref) async => kyc),
          staffAccountDeletionRequestsProvider.overrideWith(
            (ref) async => const [],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: supportedAppLocales,
          home: const StaffScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('limited reviewer only gets dashboard and registration review', (
    tester,
  ) async {
    await pump(
      tester,
      user: profile('registration_reviewer'),
      kyc: const [
        KycReviewItem(
          id: 'sub-1',
          memberId: 'member-1',
          memberNo: 'MD-000001',
          fullName: 'Pending Member',
          version: 2,
          status: 'submitted',
          ageHours: 4,
        ),
      ],
    );

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Registration review (1)'), findsOneWidget);
    expect(find.text('Support tasks'), findsNothing);
    expect(find.text('Treasurer tools'), findsNothing);
    expect(find.text('Cashier desk'), findsNothing);
    expect(find.text('Accounting'), findsNothing);
  });

  testWidgets('support account gets task queue with count badge', (
    tester,
  ) async {
    final repository = FakeStaffRepository()
      ..taskBoard = const StaffTaskBoard(
        items: [],
        queueCounts: {'general': 1},
        statusCounts: {'open': 1, 'in_progress': 1},
      );
    await pump(tester, user: profile('support'), repository: repository);

    expect(find.text('Support tasks (2)'), findsOneWidget);
    expect(find.textContaining('Registration review'), findsNothing);
    expect(find.text('Treasurer tools'), findsNothing);
    expect(find.text('Accounting'), findsNothing);

    await tester.tap(find.text('Support tasks (2)'));
    await tester.pumpAndSettle();
    expect(find.text('No tasks assigned in this queue.'), findsOneWidget);
  });

  testWidgets('loan officer lands on loan task queue and cannot access cash', (
    tester,
  ) async {
    await pump(tester, user: profile('loan_officer'));

    expect(find.text('Loan tasks'), findsOneWidget);
    expect(find.text('Treasurer tools'), findsNothing);
    expect(find.text('Accounting'), findsNothing);
    await tester.tap(find.text('Loan tasks'));
    await tester.pumpAndSettle();
    expect(find.text('No tasks assigned in this queue.'), findsOneWidget);
  });

  testWidgets('cashier gets pending purchase queue without cash posting', (
    tester,
  ) async {
    final repository = FakeStaffRepository()
      ..pending = const [
        PendingPurchaseRequest(
          id: 'request-1',
          shares: 5,
          fullName: 'Waiting Buyer',
          memberNo: 'MD-000123',
        ),
      ];
    await pump(tester, user: profile('cashier'), repository: repository);

    expect(find.text('Cashier desk'), findsOneWidget);
    expect(find.text('Treasurer tools'), findsNothing);
    expect(find.text('Registration review'), findsNothing);
    await tester.tap(find.text('Cashier desk'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Waiting Buyer'), findsOneWidget);
    expect(find.text('Confirm purchase'), findsOneWidget);
    expect(find.text('Post cash entry'), findsNothing);
  });

  testWidgets(
    'accountant and finance manager get accounting and no cashier tab',
    (tester) async {
      for (final role in ['accountant', 'finance_manager']) {
        await pump(tester, user: profile(role));

        expect(find.text('Accounting'), findsOneWidget, reason: role);
        expect(find.text('Treasurer tools'), findsNothing, reason: role);
        expect(find.text('Cashier desk'), findsNothing, reason: role);
        expect(find.text('Registration review'), findsNothing, reason: role);
        expect(find.text('Balance check'), findsWidgets, reason: role);
      }
    },
  );

  testWidgets('admin retains review, tasks, treasury and governance tabs', (
    tester,
  ) async {
    await pump(tester, user: profile('admin'));

    expect(find.text('Registration review'), findsOneWidget);
    expect(find.text('Support tasks'), findsOneWidget);
    expect(find.text('Treasurer tools'), findsOneWidget);
    expect(find.text('Accounting'), findsOneWidget);
    expect(find.text('Board chair tools'), findsOneWidget);
    expect(find.text('Secretary tools'), findsOneWidget);
    expect(find.text('Control committee tools'), findsOneWidget);
    expect(find.text('Balance check'), findsWidgets);
  });

  testWidgets('ordinary members are refused the staff screen', (tester) async {
    await pump(tester, user: profile(''));

    expect(find.text('You do not have access to this area.'), findsOneWidget);
    expect(find.text('Registration review'), findsNothing);
    expect(find.text('Treasurer tools'), findsNothing);
  });
}

StaffRole _parseRole(String value) => switch (value) {
  'secretary' => StaffRole.secretary,
  'treasurer' => StaffRole.treasurer,
  'board_chair' => StaffRole.boardChair,
  'control_committee' => StaffRole.controlCommittee,
  'admin' => StaffRole.admin,
  'registration_reviewer' => StaffRole.registrationReviewer,
  'support' => StaffRole.support,
  'cashier' => StaffRole.cashier,
  'loan_officer' => StaffRole.loanOfficer,
  'accountant' => StaffRole.accountant,
  'finance_manager' => StaffRole.financeManager,
  _ => StaffRole.member,
};

class _FixedShareStateController extends ShareStateController {
  _FixedShareStateController(this._value);

  final ShareStateViewData _value;

  @override
  Future<ShareStateViewData> build() async => _value;
}
