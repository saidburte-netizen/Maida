import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/notifications/domain/notification_models.dart';
import 'package:maida_sacco/features/notifications/domain/notification_repository.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<AppNotification>> list({
    bool unreadOnly = false,
    int limit = 30,
  }) async {
    final response = await _client.rpc<dynamic>(
      'list_my_notifications',
      params: {'p_unread_only': unreadOnly, 'p_limit': limit},
    );
    return _list(response, AppNotification.fromJson);
  }

  @override
  Future<void> markRead(String id) async {
    await _client.rpc<dynamic>(
      'mark_notification_read',
      params: {'p_id': id},
    );
  }

  @override
  Future<int> markAllRead() async {
    final result = await _client.rpc<dynamic>('mark_all_notifications_read');
    if (result is Map) {
      return (result['marked'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  @override
  Stream<void> watch() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const Stream<void>.empty();
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .map((_) {})
        .handleError((Object _) {});
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => parse(item.cast<String, dynamic>()))
          .toList();
    }
    if (value is Map) {
      return [parse(value.cast<String, dynamic>())];
    }
    throw const ServerFailure();
  }
}
