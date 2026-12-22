import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/l10n/supported_locales.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/app_update/presentation/app_update_providers.dart';
import 'features/app_update/presentation/update_required_screen.dart';
import 'features/settings/presentation/settings_controller.dart';

class MaidaApp extends ConsumerWidget {
  const MaidaApp({super.key});

  static const _localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final locale = settings.valueOrNull?.locale ?? const Locale('en');
    final updateRequired =
        ref.watch(appUpdateRequiredProvider).valueOrNull ?? false;
    if (updateRequired) {
      return MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: _localizationsDelegates,
        supportedLocales: supportedAppLocales,
        home: const UpdateRequiredScreen(),
      );
    }
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: _localizationsDelegates,
      supportedLocales: supportedAppLocales,
      routerConfig: router,
    );
  }
}
