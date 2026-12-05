import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_models.dart';
import 'package:maida_sacco/features/valuation/presentation/valuation_providers.dart';
import 'package:maida_sacco/features/valuation/presentation/widgets/audited_share_value_card.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required Future<ValuationMetrics?> metrics,
    bool offline = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          valuationMetricsProvider.overrideWith((ref) => metrics),
          isOfflineProvider.overrideWithValue(offline),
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
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: AuditedShareValueCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows VPS, EPS, fiscal year and audited date', (tester) async {
    await pumpCard(
      tester,
      metrics: Future.value(
        ValuationMetrics(
          fiscalYear: 2024,
          fiscalYearEndDate: 'Sene 30',
          netAssets: '30000.00',
          shareBasis: 'authorized',
          asOf: DateTime.utc(2026, 1, 2, 9),
          source: 'audited',
          eps: '1.20',
          vps: '30.00',
        ),
      ),
    );

    expect(find.text('Audited share value'), findsOneWidget);
    expect(find.text('ETB 30.00'), findsOneWidget);
    expect(find.text('ETB 1.20'), findsOneWidget);
    expect(find.text('2024'), findsOneWidget);
    expect(find.textContaining('Audited, as of'), findsOneWidget);
    expect(find.textContaining('Sene 30'), findsOneWidget);
  });

  testWidgets('shows an empty state before approval', (tester) async {
    await pumpCard(tester, metrics: Future.value(null));

    expect(find.text('Audited valuation not published yet'), findsOneWidget);
    expect(
      find.text(
        'The board has not approved annual results for the share value card.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows the offline indicator with cached metrics', (
    tester,
  ) async {
    await pumpCard(
      tester,
      offline: true,
      metrics: Future.value(
        ValuationMetrics(
          fiscalYear: 2023,
          fiscalYearEndDate: 'Sene 30',
          netAssets: '10000.00',
          shareBasis: 'sold',
          asOf: DateTime.utc(2025, 1, 2, 9),
          source: 'audited',
          eps: '0.50',
          vps: '10.00',
        ),
      ),
    );

    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(find.text('ETB 10.00'), findsOneWidget);
  });
}
