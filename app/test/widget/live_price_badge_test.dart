import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/features/share_state/presentation/widgets/live_price_badge.dart';

void main() {
  testWidgets('shows LIVE badge only in live mode', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LivePriceBadge(live: true))),
    );
    expect(find.text('LIVE'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LivePriceBadge(live: false))),
    );
    expect(find.text('LIVE'), findsNothing);
  });
}
