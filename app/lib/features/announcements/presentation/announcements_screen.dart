import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/announcements/domain/announcement_models.dart';
import 'package:maida_sacco/features/announcements/presentation/announcement_providers.dart';

class AnnouncementsScreen extends ConsumerWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(announcementsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.announcementsTitle)),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: announcements.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async => ref.invalidate(announcementsProvider),
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 80),
                            const Icon(
                              Icons.campaign_outlined,
                              size: 56,
                              color: AppColors.slate,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.noAnnouncements,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _AnnouncementCard(
                            item: items[index],
                            onTap: () => _open(context, ref, items[index]),
                          ),
                        ),
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(announcementsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    Announcement item,
  ) async {
    if (!item.isRead) {
      try {
        await ref.read(announcementRepositoryProvider).markRead(item.id);
        ref.invalidate(announcementsProvider);
      } catch (_) {
        // The detail is still readable if the read receipt cannot be saved.
      }
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.body),
              if (item.publishedAt != null) ...[
                const SizedBox(height: 12),
                Text(
                  AddisTime.format(item.publishedAt!),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.item, required this.onTap});

  final Announcement item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: item.isRead
              ? AppColors.navy.withValues(alpha: 0.1)
              : AppColors.gold.withValues(alpha: 0.2),
          foregroundColor: AppColors.navy,
          child: Icon(item.pinned ? Icons.push_pin : Icons.campaign_outlined),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (item.publishedAt != null) ...[
              const SizedBox(height: 4),
              Text(
                AddisTime.format(item.publishedAt!),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        trailing: item.isRead
            ? null
            : const Icon(Icons.circle, size: 10, color: AppColors.gold),
        onTap: onTap,
      ),
    );
  }
}
