import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/cache/cache_store.dart';
import 'app.dart';
import 'features/share_state/data/cached_share_state_repository.dart';
import 'features/share_state/data/supabase_share_state_repository.dart';
import 'features/share_state/presentation/share_state_controller.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    final config = AppConfig.fromEnvironment();
    await Hive.initFlutter();
    await Supabase.initialize(url: config.supabaseUrl, anonKey: config.supabaseAnonKey);

    final cache = await CacheStore.open('anonymous');
    final repo = CachedShareStateRepository(
      SupabaseShareStateRepository(Supabase.instance.client),
      cache,
    );

    final app = ProviderScope(
      overrides: [
        shareStateRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaidaApp(),
    );

    if (config.sentryEnabled) {
      await SentryFlutter.init((options) {
        options.dsn = config.sentryDsn;
        options.environment = config.appEnv;
      }, appRunner: () => runApp(app));
    } else {
      runApp(app);
    }
  }, (error, stack) {
    // Sentry captures when configured; logger can be added here.
  });
}
