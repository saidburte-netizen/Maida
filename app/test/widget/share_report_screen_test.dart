import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/presentation/share_report_screen.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_history_chart.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/share_report_cash_shares_chart.dart';

const _summary = ShareReportSummary(
  price: '150.00',
  soldShares: 2,
  remainingShares: 99998,
  pooledCash: '230.00',
  netOtherAssets: '70.00',
  holders: 2,
  totalIssued: 3,
  totalRedeemed: 1,
);

final _series = <ShareReportPoint>[
  ShareReportPoint(
    day: DateTime.utc(2026, 12, 21),
    price: '100.00',
    pooledCash: '200.00',
    soldShares: 2,
    issued: 2,
    redeemed: 0,
  ),
  ShareReportPoint(
    day: DateTime.utc(2026, 12, 22),
    price: '150.00',
    pooledCash: '230.00',
    soldShares: 2,
    issued: 3,
    redeemed: 1,
  ),
];

Future<void> _pump(
  WidgetTester tester,
  ShareReport report,
  List<int> calls,
) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        shareReportProvider.overrideWith((ref, days) async {
          calls.add(days);
          return report;
        }),
        sharePriceEventsProvider.overrideWith(
          (ref) => const Stream<int>.empty(),
        ),
        shareCandlesProvider.overrideWith(
          (ref, query) async => const ShareCandles(
            interval: '1D',
            from: null,
            to: null,
            snapshotCount: 0,
            candles: [],
          ),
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
        home: const ShareReportScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows summary cards and both charts', (tester) async {
    final calls = <int>[];
    await _pump(tester, ShareReport(summary: _summary, series: _series), calls);

    expect(calls, [30]);
    expect(find.text('Share price'), findsWidgets);
    expect(find.text('ETB 150.00'), findsWidgets);
    expect(find.text('2'), findsWidgets);
    expect(find.text('99998'), findsOneWidget);
    expect(find.text('ETB 230.00'), findsOneWidget);
    expect(find.text('Holders'), findsOneWidget);
    expect(find.text('3 / 1'), findsOneWidget);
    expect(find.byType(PriceHistoryChart), findsOneWidget);
    expect(find.byType(ShareReportCashSharesChart), findsOneWidget);
  });

  testWidgets('switches between 7, 30 and 90 day ranges', (tester) async {
    final calls = <int>[];
    await _pump(tester, ShareReport(summary: _summary, series: _series), calls);

    await tester.tap(find.text('7 days'));
    await tester.pumpAndSettle();
    expect(calls.last, 7);

    await tester.tap(find.text('90 days'));
    await tester.pumpAndSettle();
    expect(calls.last, 90);
  });

  testWidgets('shows an empty state when there is no chart data', (
    tester,
  ) async {
    final calls = <int>[];
    await _pump(
      tester,
      const ShareReport(summary: _summary, series: <ShareReportPoint>[]),
      calls,
    );

    expect(find.text('No share report data yet'), findsOneWidget);
    expect(find.byType(PriceHistoryChart), findsNothing);
    expect(find.byType(ShareReportCashSharesChart), findsNothing);
  });
}
