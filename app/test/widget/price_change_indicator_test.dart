import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_change_indicator.dart';

void main() {
  testWidgets('shows an up arrow, amount and percent for a rise', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PriceChangeIndicator(
            change: PriceChange(current: '110.00', previous: '100.00'),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    expect(find.text('↑ ETB 10.00 (+10.0%)'), findsOneWidget);
    final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_upward));
    expect(icon.color, AppColors.success);
  });

  testWidgets('shows a down arrow and red styling for a fall', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PriceChangeIndicator(
            change: PriceChange(current: '90.00', previous: '100.00'),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
    expect(find.text('↓ ETB 10.00 (-10.0%)'), findsOneWidget);
    final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_downward));
    expect(icon.color, AppColors.alert);
  });
}
