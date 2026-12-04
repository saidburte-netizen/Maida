import 'notification_models.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> list({
    bool unreadOnly = false,
    int limit = 30,
  });

  Future<void> markRead(String id);

  Future<int> markAllRead();

  /// Emits whenever the signed-in user's notification rows change.
  Stream<void> watch();
}
