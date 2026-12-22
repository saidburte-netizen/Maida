import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:maida_sacco/app.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/app_update/domain/app_requirements.dart';
import 'package:maida_sacco/features/app_update/presentation/app_update_providers.dart';
import 'package:maida_sacco/features/app_update/presentation/update_required_screen.dart';

Future<void> _pump(WidgetTester tester, {required bool required}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appRequirementsProvider.overrideWith(
          (ref) async => const AppRequirements(minBuild: 33, storeUrl: ''),
        ),
        installedBuildNumberProvider.overrideWith((ref) async => 32),
        appUpdateRequiredProvider.overrideWith((ref) async => required),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const UpdateRequiredScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the required update and store button', (tester) async {
    await _pump(tester, required: true);

    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Minimum required build: 33'), findsOneWidget);
    expect(find.byKey(const Key('update-required-button')), findsOneWidget);
  });

  testWidgets('no back button is available on the update page', (tester) async {
    await _pump(tester, required: true);

    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('the app shows only the update page when an update is required', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appRequirementsProvider.overrideWith(
            (ref) async => const AppRequirements(minBuild: 33, storeUrl: ''),
          ),
          appUpdateRequiredProvider.overrideWith((ref) async => true),
        ],
        child: const MaidaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    expect(find.text('Update required'), findsOneWidget);
    expect(find.byType(Navigator), findsOneWidget);
  });
}
