import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/network/supabase_provider.dart';
import 'package:maida_sacco/features/announcements/data/supabase_announcement_repository.dart';
import 'package:maida_sacco/features/announcements/domain/announcement_models.dart';
import 'package:maida_sacco/features/announcements/domain/announcement_repository.dart';

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  return SupabaseAnnouncementRepository(ref.watch(supabaseClientProvider));
});

final announcementsProvider = FutureProvider.autoDispose<List<Announcement>>((
  ref,
) {
  return ref.watch(announcementRepositoryProvider).list();
});

final adminAnnouncementsProvider =
    FutureProvider.autoDispose.family<List<Announcement>, String?>((
      ref,
      status,
    ) {
      return ref
          .watch(announcementRepositoryProvider)
          .listAdmin(status: status);
    });
