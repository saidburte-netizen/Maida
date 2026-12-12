import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_pooling_screen.dart';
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
  testWidgets('treasurer sees add cash but not add shares', (tester) async {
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

    expect(find.text('Add cash'), findsOneWidget);
    expect(find.text('Add shares'), findsNothing);
  });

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
    expect(find.text('Add cash'), findsOneWidget);
    expect(find.text('Add shares'), findsOneWidget);
  });
}
