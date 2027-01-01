import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';
import 'package:maida_sacco/features/staff/presentation/admin_share_price_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(Object());
  });

  SharePricing livePricing() => SharePricing(
    pooledCash: '1000.00',
    netOtherAssets: '0.00',
    soldShares: 10,
    authorizedShares: 1000,
    availableShares: 990,
    offerPrice: '100.00',
    computedPrice: '100.00',
    priceBasis: 'offer',
    asOf: DateTime.utc(2026, 1, 1),
    priceUpdateHours: 0,
    liveMode: true,
  );

  List<Override> overridesFor(StaffRepository repository) => [
    staffRepositoryProvider.overrideWithValue(repository),
    sharePricingProvider.overrideWith((ref) async => livePricing()),
    sharePriceHistoryProvider.overrideWith((ref, limit) async {
      return const <SharePricePoint>[];
    }),
    priceChangeProvider.overrideWith((ref) async => null),
  ];

  Future<void> pumpScreen(WidgetTester tester, List<Override> overrides) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AdminSharePriceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('offers Live (0) and saves price_update_hours as 0', (
    tester,
  ) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await pumpScreen(tester, overridesFor(repository));

    final liveButton = find.widgetWithText(
      OutlinedButton,
      'Live (updates on every change)',
    );
    expect(liveButton, findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '1h'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '6h'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '12h'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '24h'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '48h'), findsOneWidget);

    await tester.tap(liveButton);
    await tester.pumpAndSettle();

    verify(
      () => repository.updateSetting(key: 'price_update_hours', value: 0),
    ).called(1);
    expect(
      find.text('Live price enabled (updates on every change).'),
      findsOneWidget,
    );
  });

  testWidgets('maps forbidden errors to a permission message', (tester) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(Exception('forbidden'));

    await pumpScreen(tester, overridesFor(repository));
    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Live (updates on every change)'),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No permission to change price settings.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the real validation_failed message', (tester) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(Exception('validation_failed: hours must be 0 to 168'));

    await pumpScreen(tester, overridesFor(repository));
    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Live (updates on every change)'),
    );
    await tester.pumpAndSettle();

    expect(find.text('hours must be 0 to 168'), findsOneWidget);
  });

  testWidgets('rejects custom hours above 168', (tester) async {
    final repository = _MockStaffRepository();
    await pumpScreen(tester, overridesFor(repository));

    await tester.enterText(find.byType(TextField).first, '169');
    final saveButton = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Hours must be 0 (live) to 168.'), findsOneWidget);
    verifyNever(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    );
  });
}
