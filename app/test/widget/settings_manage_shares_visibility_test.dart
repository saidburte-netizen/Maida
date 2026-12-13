import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/settings/presentation/account_deletion_providers.dart';
import 'package:maida_sacco/features/settings/presentation/settings_screen.dart';

void main() {
  MemberProfile profile({required Set<StaffRole> roles}) {
    return MemberProfile(
      id: '11111111-1111-1111-1111-111111111111',
      memberNo: 'M-001',
      fullName: 'Test User',
      status: MemberStatus.verified,
      roles: roles,
    );
  }

  Future<void> pump(WidgetTester tester, {required MemberProfile p}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async => p),
          myAccountDeletionRequestsProvider.overrideWith(
            (ref) async => const [],
          ),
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
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Manage shares tile visible for admin only', (tester) async {
    await pump(tester, p: profile(roles: {StaffRole.member, StaffRole.admin}));

    expect(find.text('Manage shares'), findsOneWidget);
  });

  testWidgets('Manage shares tile hidden for non-admin', (tester) async {
    await pump(
      tester,
      p: profile(roles: {StaffRole.member, StaffRole.treasurer}),
    );

    expect(find.text('Manage shares'), findsNothing);
  });
}
