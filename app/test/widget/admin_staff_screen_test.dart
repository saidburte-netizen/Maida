import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/data/fake_staff_repository.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/admin_staff_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

void main() {
  const adminProfile = MemberProfile(
    id: 'admin-id',
    memberNo: 'MD-ADMIN',
    fullName: 'Admin User',
    status: MemberStatus.verified,
    roles: {StaffRole.member, StaffRole.admin},
  );

  Future<FakeStaffRepository> pump(
    WidgetTester tester, {
    List<StaffMember> staff = const [],
  }) async {
    final repository = FakeStaffRepository()..staff = staff;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffRepositoryProvider.overrideWithValue(repository),
          profileProvider.overrideWith((ref) async => adminProfile),
          isOfflineProvider.overrideWithValue(false),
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
          home: const AdminStaffScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('admin creates staff with generated password and chosen role', (
    tester,
  ) async {
    final repository = await pump(tester);

    await tester.tap(find.text('Add Staff'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);

    final fields = find.descendant(
      of: dialog,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), 'New Reviewer');
    await tester.enterText(fields.at(1), 'reviewer.new@example.com');
    await tester.enterText(fields.at(2), '+251911223344');
    await tester.enterText(fields.at(3), 'Registration officer');

    final passwordField = tester.widget<TextFormField>(fields.at(4));
    final generatedPassword = passwordField.controller!.text;
    expect(generatedPassword.length, greaterThanOrEqualTo(8));

    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.byType(DropdownButtonFormField<String>),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registration reviewer').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Create')),
    );
    await tester.pumpAndSettle();

    expect(repository.createStaffCalls, 1);
    expect(repository.lastCreatedStaffEmail, 'reviewer.new@example.com');
    expect(repository.lastCreatedStaffPassword, generatedPassword);
    expect(repository.lastCreatedStaffRole, 'registration_reviewer');
    expect(repository.staff.single.roles, ['registration_reviewer']);
    expect(find.text('New Reviewer'), findsOneWidget);
  });

  testWidgets('disable keeps role optional and preserves existing roles', (
    tester,
  ) async {
    final repository = await pump(
      tester,
      staff: const [
        StaffMember(
          userId: 'staff-legacy',
          displayName: 'Legacy Officer',
          email: 'legacy@example.com',
          title: 'Officer',
          phone: '+251911000001',
          active: true,
          roles: ['secretary', 'support'],
        ),
      ],
    );

    await tester.ensureVisible(find.text('Disable'));
    await tester.tap(find.text('Disable'));
    await tester.pumpAndSettle();
    expect(find.text('Disable staff account?'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(repository.updateStaffCalls, 1);
    expect(repository.lastUpdatedStaffId, 'staff-legacy');
    expect(repository.lastUpdatedActive, false);
    expect(repository.lastUpdatedRole, isNull);
    expect(repository.staff.single.active, false);
    expect(repository.staff.single.roles, ['secretary', 'support']);
    expect(find.text('Enable'), findsOneWidget);
  });

  testWidgets('reset password confirms a typed password', (tester) async {
    final repository = await pump(
      tester,
      staff: const [
        StaffMember(
          userId: 'staff-reset',
          displayName: 'Reset Target',
          email: 'reset@example.com',
          active: true,
          roles: ['cashier'],
        ),
      ],
    );

    await tester.ensureVisible(find.text('Reset password'));
    await tester.tap(find.text('Reset password'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    final fields = find.descendant(
      of: dialog,
      matching: find.byType(TextFormField),
    );
    final generated = tester
        .widget<TextFormField>(fields.first)
        .controller!
        .text;
    expect(generated.length, greaterThanOrEqualTo(8));

    await tester.enterText(fields.first, 'TypedReset123');
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Confirm')),
    );
    await tester.pumpAndSettle();

    expect(repository.resetPasswordCalls, 1);
    expect(repository.lastStaffPassword, 'TypedReset123');
  });
}
