import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/features/announcements/domain/announcement_models.dart';
import 'package:maida_sacco/features/announcements/domain/announcement_repository.dart';

class SupabaseAnnouncementRepository implements AnnouncementRepository {
  SupabaseAnnouncementRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Announcement>> list({int limit = 20, int offset = 0}) async {
    final response = await _client.rpc<dynamic>(
      'list_announcements',
      params: {'p_limit': limit, 'p_offset': offset},
    );
    return _list(response);
  }

  @override
  Future<void> markRead(String id) async {
    await _client.rpc<dynamic>(
      'mark_announcement_read',
      params: {'p_id': id},
    );
  }

  @override
  Future<List<Announcement>> listAdmin({String? status}) async {
    final response = await _client.rpc<dynamic>(
      'list_announcements_admin',
      params: {'p_status': status, 'p_limit': 200, 'p_offset': 0},
    );
    return _list(response);
  }

  @override
  Future<Announcement> save({
    String? id,
    required String title,
    required String body,
    required String audience,
    required bool pinned,
    DateTime? expiresAt,
  }) async {
    final response = await _client.rpc<dynamic>(
      'save_announcement',
      params: {
        'p_id': id,
        'p_title': title,
        'p_body': body,
        'p_audience': audience,
        'p_pinned': pinned,
        'p_expires_at': expiresAt?.toUtc().toIso8601String(),
      },
    );
    return _one(response);
  }

  @override
  Future<void> publish(String id) async {
    await _client.rpc<dynamic>(
      'publish_announcement',
      params: {'p_id': id},
    );
  }

  @override
  Future<void> archive(String id) async {
    await _client.rpc<dynamic>(
      'archive_announcement',
      params: {'p_id': id},
    );
  }

  static List<Announcement> _list(Object? value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => Announcement.fromJson(item.cast<String, dynamic>()))
          .toList();
    }
    if (value is Map) return [_one(value)];
    throw const ServerFailure();
  }

  static Announcement _one(Object? value) {
    if (value is Map) {
      return Announcement.fromJson(value.cast<String, dynamic>());
    }
    throw const ServerFailure();
  }
}
