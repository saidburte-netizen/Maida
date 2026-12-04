import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/notifications/data/supabase_notification_repository.dart';
import 'package:maida_sacco/features/notifications/domain/notification_models.dart';
import 'package:maida_sacco/features/notifications/domain/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return SupabaseNotificationRepository(ref.watch(supabaseClientProvider));
});

final notificationsProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) {
      return ref.watch(notificationRepositoryProvider).list();
    });

final unreadNotificationCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final items = await ref
      .watch(notificationRepositoryProvider)
      .list(unreadOnly: true, limit: 100);
  return items.length;
});

final notificationEventsProvider = StreamProvider.autoDispose<void>((ref) {
  return ref.watch(notificationRepositoryProvider).watch();
});
