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
import 'package:maida_sacco/features/pools/domain/pool_models.dart';
import 'package:maida_sacco/features/pools/domain/pool_repository.dart';
import 'package:maida_sacco/features/pools/presentation/admin_pools_screen.dart';
import 'package:maida_sacco/features/pools/presentation/pool_providers.dart';

void main() {
  const overview = PoolOverview(
    pooledCash: '1000.00',
    allocated: '500.00',
    unallocated: '500.00',
    policyVersion: 1,
    minReservePct: 20,
    reserveOk: true,
    pools: [
      LiquidityPool(
        code: 'operating',
        name: 'Operating',
        balance: '500.00',
        targetPct: 10,
        minPct: 5,
        maxPct: 20,
        actualPct: 10,
      ),
    ],
  );

  MemberProfile profileWith(StaffRole role) {
    return MemberProfile(
      id: '11111111-1111-1111-1111-111111111111',
      memberNo: 'M-001',
      fullName: 'Test Staff',
      status: MemberStatus.verified,
      roles: {StaffRole.member, role},
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    required StaffRole role,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async => profileWith(role)),
          poolRepositoryProvider.overrideWithValue(_FakePoolRepository()),
          poolOverviewProvider.overrideWith((ref) async => overview),
          poolPoliciesProvider.overrideWith((ref) async => <PoolPolicy>[]),
          poolBalanceProblemsProvider.overrideWith(
            (ref) async => <PoolBalanceProblem>[],
          ),
          isOfflineProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: supportedAppLocales,
          theme: AppTheme.light(),
          home: const AdminPoolsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('treasurer can open the disbursement request dialog', (
    tester,
  ) async {
    await pumpScreen(tester, role: StaffRole.treasurer);

    expect(find.text('Disburse'), findsOneWidget);
    await tester.tap(find.text('Disburse'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Memo'), findsOneWidget);
  });

  testWidgets('control committee sees read-only pool balances', (tester) async {
    await pumpScreen(tester, role: StaffRole.controlCommittee);

    expect(find.text('Allocate to pool'), findsNothing);
    expect(find.text('Transfer between pools'), findsNothing);
    expect(find.text('Disburse'), findsNothing);
    expect(find.text('Refresh'), findsOneWidget);
  });

  testWidgets('secretary can read the pool overview', (tester) async {
    await pumpScreen(tester, role: StaffRole.secretary);

    expect(find.text('You do not have access to this area.'), findsNothing);
    expect(find.text('ETB 1000.00'), findsOneWidget);
    expect(find.text('Operations'), findsOneWidget);
  });
}

class _FakePoolRepository implements PoolRepository {
  @override
  Future<void> allocate({
    required String poolCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {}

  @override
  Future<DisburseCheck> canDisburse({
    required String poolCode,
    required String amount,
  }) async => const DisburseCheck(ok: true);

  @override
  Future<List<PoolBalanceProblem>> checkBalances() async => const [];

  @override
  Future<void> decidePolicy({
    required int version,
    required String decision,
    String? note,
  }) async {}

  @override
  Future<void> disburse({
    required String poolCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {}

  @override
  Future<PoolOverview> overview() async => const PoolOverview(
    pooledCash: '1000.00',
    allocated: '1000.00',
    unallocated: '0.00',
    policyVersion: 1,
    minReservePct: 10,
    reserveOk: true,
    pools: [
      LiquidityPool(
        code: 'OPS',
        name: 'Operations',
        balance: '1000.00',
        targetPct: 100,
        minPct: 0,
        maxPct: 100,
        actualPct: 100,
      ),
    ],
  );

  @override
  Future<List<PoolPolicy>> policies() async => const [];

  @override
  Future<int> proposePolicy({
    required Map<String, double> allocations,
    required double minReservePct,
    String? note,
  }) async => 0;

  @override
  Future<void> transfer({
    required String fromCode,
    required String toCode,
    required String amount,
    required String memo,
    required String idempotencyKey,
  }) async {}
}
