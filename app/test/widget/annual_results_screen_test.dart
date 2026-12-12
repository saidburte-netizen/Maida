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
import 'package:maida_sacco/features/valuation/domain/valuation_models.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_repository.dart';
import 'package:maida_sacco/features/valuation/presentation/admin_annual_results_screen.dart';
import 'package:maida_sacco/features/valuation/presentation/valuation_providers.dart';

void main() {
  MemberProfile profileWith(StaffRole role) {
    return MemberProfile(
      id: '11111111-1111-1111-1111-111111111111',
      memberNo: 'M-001',
      fullName: 'Test Staff',
      status: MemberStatus.verified,
      roles: {StaffRole.member, role},
    );
  }

  AnnualResult resultWith({required String createdBy}) {
    return AnnualResult(
      id: 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      fiscalYear: 2024,
      fiscalYearEndDate: 'Sene 30',
      auditedNetProfit: '1200.00',
      totalAssets: '50000.00',
      totalLiabilities: '20000.00',
      memberSavings: '15000.00',
      totalSharesAtYearEnd: 1000,
      soldSharesAtYearEnd: 1000,
      auditReportRef: 'AUD-2024.pdf',
      status: 'pending_approval',
      shareBasis: 'authorized',
      createdBy: createdBy,
      approvalStatus: 'pending',
      createdAt: DateTime.utc(2026, 1, 1),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    required StaffRole role,
    required List<AnnualResult> results,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async => profileWith(role)),
          valuationRepositoryProvider.overrideWithValue(
            _FakeValuationRepository(),
          ),
          annualResultsProvider.overrideWith((ref) async => results),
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
          home: const AdminAnnualResultsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('treasurer sees the empty state and can open the record form', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      role: StaffRole.treasurer,
      results: const <AnnualResult>[],
    );

    expect(find.text('No annual results yet'), findsOneWidget);
    expect(find.text('Record audited results'), findsOneWidget);

    await tester.tap(find.text('Record audited results'));
    await tester.pumpAndSettle();

    expect(find.text('Fiscal year'), findsOneWidget);
    expect(find.text('Audited net surplus / profit'), findsOneWidget);
  });

  testWidgets('board chair can open the approval confirmation', (tester) async {
    await pumpScreen(
      tester,
      role: StaffRole.boardChair,
      results: [resultWith(createdBy: '22222222-2222-2222-2222-222222222222')],
    );

    expect(find.text('Approve annual results'), findsOneWidget);
    await tester.tap(find.text('Approve annual results'));
    await tester.pumpAndSettle();

    expect(find.text('Approve these annual results?'), findsOneWidget);
    expect(find.textContaining('If VPS is positive'), findsOneWidget);
  });

  testWidgets('creator cannot approve their own annual result', (tester) async {
    await pumpScreen(
      tester,
      role: StaffRole.boardChair,
      results: [resultWith(createdBy: '11111111-1111-1111-1111-111111111111')],
    );

    expect(find.text('Approve annual results'), findsNothing);
    expect(
      find.text(
        'Another board or control committee member must approve this result.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('secretary sees access denied', (tester) async {
    await pumpScreen(
      tester,
      role: StaffRole.secretary,
      results: const <AnnualResult>[],
    );

    expect(find.text('You do not have access to this area.'), findsOneWidget);
  });
}

class _FakeValuationRepository implements ValuationRepository {
  @override
  Future<AnnualResultApproval> approveAnnualResults(String annualResultId) {
    throw UnimplementedError();
  }

  @override
  Future<List<AnnualResult>> annualResults() async => const [];

  @override
  Future<ValuationMetrics?> metrics() async => null;

  @override
  Future<AnnualResultSubmission> recordAnnualResults({
    required int fiscalYear,
    required String auditedNetProfit,
    required String totalAssets,
    required String totalLiabilities,
    required String memberSavings,
    required int totalSharesAtYearEnd,
    required String auditReportRef,
    required String idempotencyKey,
  }) {
    throw UnimplementedError();
  }
}
