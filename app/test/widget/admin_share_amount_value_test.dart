import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/data/fake_staff_repository.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/admin_share_amount_value_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

SharePricing _pricing({int soldShares = 0}) => SharePricing(
  pooledCash: soldShares == 0 ? '0.00' : '100.00',
  netOtherAssets: '0.00',
  soldShares: soldShares,
  authorizedShares: 1000,
  availableShares: 1000 - soldShares,
  offerPrice: '100.00',
  computedPrice: '100.00',
  priceBasis: soldShares == 0 ? 'offer' : 'computed',
  asOf: DateTime.utc(2026, 12, 31),
  priceUpdateHours: 0,
  liveMode: true,
);

Future<void> _pump(
  WidgetTester tester, {
  required FakeStaffRepository repository,
  SharePricing? pricing,
}) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffRepositoryProvider.overrideWithValue(repository),
        sharePricingProvider.overrideWith((ref) async => pricing ?? _pricing()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AdminShareAmountValueScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester, String key) {
  final field = tester.widget<TextFormField>(find.byKey(Key(key)));
  return field.controller!.text;
}

void main() {
  testWidgets('loads current data, previews price and saves the edit', (
    tester,
  ) async {
    final repository = FakeStaffRepository();
    await _pump(tester, repository: repository);

    expect(_fieldText(tester, 'share-amount-shares'), '1000');
    expect(_fieldText(tester, 'share-amount-value'), '100000.00');
    expect(find.text('ETB 100.00'), findsWidgets);
    expect(find.text('ETB 100000.00'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('share-amount-shares')),
      '2000',
    );
    await tester.enterText(
      find.byKey(const Key('share-amount-value')),
      '300000',
    );
    await tester.enterText(
      find.byKey(const Key('share-amount-reason')),
      'real opening data',
    );
    await tester.pump();

    expect(find.text('ETB 150.00'), findsOneWidget);
    expect(find.text('ETB 300000.00'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('share-amount-submit')));
    await tester.tap(find.byKey(const Key('share-amount-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Confirm share amount & value'), findsOneWidget);
    expect(find.text('real opening data'), findsWidgets);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(repository.shareAmountCalls, 1);
    expect(repository.lastShareAmountShares, 2000);
    expect(repository.lastShareAmountValue, '300000.00');
    expect(repository.lastShareAmountReason, 'real opening data');
    expect(repository.shareAmountKeys.single, isNotEmpty);
    expect(find.text('Share amount and value updated.'), findsOneWidget);
    expect(_fieldText(tester, 'share-amount-shares'), '2000');
    expect(_fieldText(tester, 'share-amount-value'), '300000.00');
  });

  testWidgets('validates share amount, total value, sold floor and reason', (
    tester,
  ) async {
    final repository = FakeStaffRepository();
    await _pump(
      tester,
      repository: repository,
      pricing: _pricing(soldShares: 10),
    );

    await tester.enterText(find.byKey(const Key('share-amount-shares')), '5');
    await tester.enterText(find.byKey(const Key('share-amount-value')), '0');
    await tester.enterText(find.byKey(const Key('share-amount-reason')), '');
    await tester.ensureVisible(find.byKey(const Key('share-amount-submit')));
    await tester.tap(find.byKey(const Key('share-amount-submit')));
    await tester.pumpAndSettle();

    expect(
      find.text('Total shares cannot be less than sold shares.'),
      findsOneWidget,
    );
    expect(find.text('Enter a positive total value.'), findsOneWidget);
    expect(find.text('Reason is required.'), findsOneWidget);
    expect(repository.shareAmountCalls, 0);
    expect(find.text('Confirm share amount & value'), findsNothing);
  });

  testWidgets('reuses the idempotency key after a failed request', (
    tester,
  ) async {
    final repository = FakeStaffRepository()
      ..shareAmountError = Exception('temporary network failure');
    await _pump(tester, repository: repository);

    await tester.enterText(
      find.byKey(const Key('share-amount-reason')),
      'real opening data',
    );
    await tester.ensureVisible(find.byKey(const Key('share-amount-submit')));
    await tester.tap(find.byKey(const Key('share-amount-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(repository.shareAmountCalls, 1);
    expect(repository.shareAmountKeys, hasLength(1));
    final firstKey = repository.shareAmountKeys.single;

    repository.shareAmountError = null;
    await tester.tap(find.byKey(const Key('share-amount-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(repository.shareAmountCalls, 2);
    expect(repository.shareAmountKeys, [firstKey, firstKey]);
    expect(find.text('Share amount and value updated.'), findsOneWidget);
  });

  testWidgets('shows the server validation message for a sold floor error', (
    tester,
  ) async {
    final repository = FakeStaffRepository()
      ..shareAmountError = Exception(
        'validation_failed: total shares cannot be less than sold shares (2)',
      );
    await _pump(tester, repository: repository);

    await tester.enterText(
      find.byKey(const Key('share-amount-reason')),
      'revalue',
    );
    await tester.ensureVisible(find.byKey(const Key('share-amount-submit')));
    await tester.tap(find.byKey(const Key('share-amount-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(
      find.text('total shares cannot be less than sold shares (2)'),
      findsOneWidget,
    );
  });
}
