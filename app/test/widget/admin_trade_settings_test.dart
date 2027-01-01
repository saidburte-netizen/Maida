import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/domain/staff_repository.dart';
import 'package:maida_sacco/features/staff/presentation/admin_settings_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

import '../support/share_trade_test_support.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

List<Override> _overrides(
  StaffRepository repository, {
  MemberProfile? profile,
  List<AdminSetting>? settings,
}) {
  return [
    staffRepositoryProvider.overrideWithValue(repository),
    adminSettingsProvider.overrideWith(
      (ref) async =>
          settings ??
          const [
            AdminSetting(
              key: 'share_market_open',
              value: true,
              description: '',
            ),
            AdminSetting(
              key: 'share_approval_limit_etb',
              value: 0,
              description: '',
            ),
            AdminSetting(
              key: 'share_message_rate_limit',
              value: 30,
              description: '',
            ),
            AdminSetting(
              key: 'share_public_name',
              value: 'Maida SACCO share',
              description: '',
            ),
          ],
    ),
    profileProvider.overrideWith(
      (ref) async =>
          profile ??
          tradeTestProfile(
            id: 'staff-admin',
            fullName: 'Admin User',
            roles: {StaffRole.member, StaffRole.admin},
          ),
    ),
    isOfflineProvider.overrideWithValue(false),
  ];
}

void main() {
  setUpAll(() {
    registerFallbackValue(Object());
  });

  testWidgets('lists trade settings and toggles the market switch', (
    tester,
  ) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await pumpTradeApp(
      tester,
      overrides: _overrides(repository),
      home: const AdminSettingsScreen(),
    );

    expect(find.text('Share market open'), findsOneWidget);
    expect(find.text('Market open'), findsOneWidget);
    expect(find.text('Trade approval limit (ETB)'), findsOneWidget);
    expect(find.text('Unlimited'), findsOneWidget);
    expect(find.text('Message rate limit (per 10 min)'), findsOneWidget);
    expect(find.text('30 per 10 minutes'), findsOneWidget);
    expect(find.text('Public share name'), findsOneWidget);
    expect(find.text('Maida SACCO share'), findsOneWidget);

    await tester.tap(find.text('Share market open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('setting-market-open-switch')), findsOneWidget);
    expect(find.text('Market open'), findsWidgets);

    await tester.tap(find.byKey(const Key('setting-market-open-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Trading is closed'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    verify(
      () => repository.updateSetting(key: 'share_market_open', value: false),
    ).called(1);
    expect(find.text('Admin Setting Saved'), findsOneWidget);
  });

  testWidgets('validates and saves the trade approval limit as a decimal', (
    tester,
  ) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await pumpTradeApp(
      tester,
      overrides: _overrides(repository),
      home: const AdminSettingsScreen(),
    );

    await tester.tap(find.text('Trade approval limit (ETB)'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('setting-value-field')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('setting-value-field')), 'abc');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(find.text('Admin Setting Invalid'), findsOneWidget);
    verifyNever(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('setting-value-field')),
      '2500.50',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    verify(
      () => repository.updateSetting(
        key: 'share_approval_limit_etb',
        value: 2500.5,
      ),
    ).called(1);
  });

  testWidgets('validates and saves the chat rate limit', (tester) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await pumpTradeApp(
      tester,
      overrides: _overrides(repository),
      home: const AdminSettingsScreen(),
    );

    await tester.tap(find.text('Message rate limit (per 10 min)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('setting-value-field')), '0');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(
      find.text('Enter a whole number between 1 and 200.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('setting-value-field')), '45');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    verify(
      () =>
          repository.updateSetting(key: 'share_message_rate_limit', value: 45),
    ).called(1);
  });

  testWidgets('validates and saves the public share name', (tester) async {
    final repository = _MockStaffRepository();
    when(
      () => repository.updateSetting(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});

    await pumpTradeApp(
      tester,
      overrides: _overrides(repository),
      home: const AdminSettingsScreen(),
    );

    await tester.tap(find.text('Public share name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('setting-value-field')), '');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(
      find.text('Enter a name between 1 and 80 characters.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('setting-value-field')),
      'Maida Shares',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    verify(
      () => repository.updateSetting(
        key: 'share_public_name',
        value: 'Maida Shares',
      ),
    ).called(1);
  });

  testWidgets('non-admin sees access denied', (tester) async {
    final repository = _MockStaffRepository();
    await pumpTradeApp(
      tester,
      overrides: _overrides(repository, profile: tradeTestProfile()),
      home: const AdminSettingsScreen(),
    );
    expect(find.text('You do not have access to this area.'), findsOneWidget);
  });
}
