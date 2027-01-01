import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';

const appTestDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

MemberProfile tradeTestProfile({
  String id = 'member-1',
  String fullName = 'Test Member',
  String memberNo = 'MD-000001',
  MemberStatus status = MemberStatus.verified,
  Set<StaffRole> roles = const {StaffRole.member},
}) {
  return MemberProfile(
    id: id,
    memberNo: memberNo,
    fullName: fullName,
    status: status,
    roles: roles,
  );
}

void tradeTestView(WidgetTester tester, {Size size = const Size(900, 1800)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpTradeApp(
  WidgetTester tester, {
  required Widget home,
  required List<Override> overrides,
  Size size = const Size(900, 1800),
}) async {
  tradeTestView(tester, size: size);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: appTestDelegates,
        supportedLocales: supportedAppLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<GoRouter> pumpTradeRouter(
  WidgetTester tester, {
  required List<RouteBase> routes,
  required String initialLocation,
  required List<Override> overrides,
  Size size = const Size(900, 1800),
}) async {
  tradeTestView(tester, size: size);
  final router = GoRouter(initialLocation: initialLocation, routes: routes);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: appTestDelegates,
        supportedLocales: supportedAppLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
