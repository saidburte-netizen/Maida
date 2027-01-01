import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/errors/app_failure.dart';
import 'core/errors/error_reporter.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/l10n/supported_locales.dart';
import 'core/widgets/app_error_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  final reporter = ErrorReporter(sentryEnabled: config.sentryEnabled);

  FlutterError.onError = (details) {
    reporter.reportFlutterError(details);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    unawaited(reporter.report(error, stack, context: 'platform'));
    return true;
  };
  ErrorWidget.builder = (details) => _FatalErrorApp(details: details);

  await Hive.initFlutter();
  await Supabase.initialize(
    url: config.supabaseUrl,
    anonKey: config.supabaseAnonKey,
  );

  // Preserve Riverpod 2 behavior: surface provider failures immediately so the
  // UI can show its retry/error state instead of waiting on background retries.
  final app = ProviderScope(retry: (_, _) => null, child: const MaidaApp());
  Future<void> runAppInZone() async {
    runZonedGuarded(
      () => runApp(app),
      (error, stack) =>
          unawaited(reporter.report(error, stack, context: 'zone')),
    );
  }

  if (config.sentryEnabled) {
    await SentryFlutter.init((options) {
      options
        ..dsn = config.sentryDsn
        ..environment = config.appEnv
        ..sendDefaultPii = false
        ..tracesSampleRate = 0.1;
    }, appRunner: runAppInZone);
  } else {
    await runAppInZone();
  }
}

class _FatalErrorApp extends StatelessWidget {
  const _FatalErrorApp({required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: supportedAppLocales,
      home: const Scaffold(
        body: SafeArea(child: AppErrorView(error: UnknownFailure())),
      ),
    );
  }
}
