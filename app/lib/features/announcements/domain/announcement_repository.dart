import 'announcement_models.dart';

abstract class AnnouncementRepository {
  Future<List<Announcement>> list({int limit = 20, int offset = 0});

  Future<void> markRead(String id);

  Future<List<Announcement>> listAdmin({String? status});

  Future<Announcement> save({
    String? id,
    required String title,
    required String body,
    required String audience,
    required bool pinned,
    DateTime? expiresAt,
  });

  Future<void> publish(String id);

  Future<void> archive(String id);
}
