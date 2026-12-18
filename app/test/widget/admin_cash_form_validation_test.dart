import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_pooling_screen.dart';

void main() {
  SharePricing pricing() {
    return SharePricing(
      pooledCash: '1000.00',
      netOtherAssets: '0.00',
      soldShares: 10,
      authorizedShares: 1000,
      availableShares: 990,
      offerPrice: '100.00',
      computedPrice: '100.00',
      priceBasis: 'offer',
      asOf: DateTime.utc(2026, 1, 1),
    );
  }

  testWidgets('Add adjustment form validates amount', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharePricingProvider.overrideWith((ref) async => pricing()),
          cashLedgerProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AdminCashPoolingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add adjustment'));
    await tester.pumpAndSettle();

    expect(find.text('Add adjustment'), findsWidgets);

    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a positive amount'), findsOneWidget);
  });
}
