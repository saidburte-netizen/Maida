class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.pinned,
    required this.status,
    this.publishedAt,
    this.expiresAt,
    this.isRead = false,
    this.createdAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      audience: json['audience'] as String? ?? 'members',
      pinned: json['pinned'] as bool? ?? false,
      status: json['status'] as String? ?? 'draft',
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
      expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? ''),
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String title;
  final String body;
  final String audience;
  final bool pinned;
  final String status;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final bool isRead;
  final DateTime? createdAt;
}
