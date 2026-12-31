import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/presentation/admin_console_screen.dart';

MemberProfile _profile(Set<StaffRole> roles) => MemberProfile(
  id: 'u1',
  memberNo: 'M-1',
  fullName: 'Admin',
  phone: '+251900000000',
  status: MemberStatus.verified,
  roles: {StaffRole.member, ...roles},
);

void main() {
  testWidgets('admin sees management sections in hub', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith(
            (ref) async => _profile({StaffRole.admin}),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AdminConsoleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cash & shares'), findsOneWidget);
    expect(find.text('Income / expense adjustment'), findsOneWidget);
    expect(find.text('Shares'), findsOneWidget);
    expect(find.text('Share amount & value'), findsOneWidget);
    expect(find.text('Share price & update hours'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Staff & roles'), 300);
    await tester.pumpAndSettle();
    expect(find.text('Approvals / KYC'), findsOneWidget);
    expect(find.text('Staff & roles'), findsOneWidget);
  });

  testWidgets('non-admin cannot access manage shares hub', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith(
            (ref) async => _profile({StaffRole.treasurer}),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AdminConsoleScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cash & shares'), findsNothing);
    expect(find.text('Income / expense adjustment'), findsNothing);
    expect(find.text('Shares'), findsNothing);
  });
}
