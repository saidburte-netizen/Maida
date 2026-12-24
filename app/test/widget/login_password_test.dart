import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/auth/data/fake_auth_repository.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/auth/presentation/login_screen.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required FakeAuthRepository auth,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          isOfflineProvider.overrideWithValue(false),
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
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('password login is the only sign-in mode', (tester) async {
    final auth = FakeAuthRepository();
    await pump(tester, auth: auth);

    expect(find.text('Sign in'), findsWidgets);
    expect(
      find.widgetWithText(TextFormField, 'Email or phone'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Sign in with a one-time code'), findsNothing);
    expect(find.text("I'm not a robot"), findsNothing);
  });

  testWidgets('shows validation when password sign in is empty', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await pump(tester, auth: auth);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    // Form validation blocks submission (no signed-in user).
    expect(auth.currentUser, isNull);
    expect(
      find.widgetWithText(TextFormField, 'Email or phone'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    // At least one validation error is rendered.
    final errors = tester
        .widgetList<InputDecorator>(find.byType(InputDecorator))
        .where((d) => d.decoration.errorText != null)
        .length;
    expect(errors, greaterThanOrEqualTo(1));
  });

  testWidgets('shows wrong-password error from auth', (tester) async {
    final auth = FakeAuthRepository()
      ..signInWithPasswordError = const AuthException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      );
    await pump(tester, auth: auth);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email or phone'),
      'user@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'wrongpass1',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('The username or password is incorrect.'), findsOneWidget);
  });
}
