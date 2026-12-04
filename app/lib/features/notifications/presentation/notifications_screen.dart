import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/notifications/domain/notification_models.dart';
import 'package:maida_sacco/features/notifications/presentation/notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _busy = false;
  String? _actionError;

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);
    final offline = ref.watch(isOfflineProvider);
    ref.listen(notificationEventsProvider, (previous, next) {
      if (next.hasValue) {
        ref
          ..invalidate(notificationsProvider)
          ..invalidate(unreadNotificationCountProvider);
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.notificationsTitle),
        actions: [
          TextButton(
            onPressed: _busy || offline
                ? null
                : () => _markAllRead(context),
            child: Text(context.l10n.markAllRead),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            if (_actionError != null)
              MaterialBanner(
                content: Text(_actionError!),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _actionError = null),
                    child: Text(context.l10n.done),
                  ),
                ],
              ),
            Expanded(
              child: notifications.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async {
                    ref
                      ..invalidate(notificationsProvider)
                      ..invalidate(unreadNotificationCountProvider);
                  },
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 80),
                            Icon(
                              Icons.notifications_off_outlined,
                              size: 56,
                              color: AppColors.slate.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.noNotifications,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.l10n.notificationsSubtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _NotificationCard(
                            item: items[index],
                            onTap: () => _markRead(context, items[index]),
                          ),
                        ),
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(notificationsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markRead(
    BuildContext context,
    AppNotification item,
  ) async {
    if (!item.isUnread) return;
    try {
      await ref.read(notificationRepositoryProvider).markRead(item.id);
      ref
        ..invalidate(notificationsProvider)
        ..invalidate(unreadNotificationCountProvider);
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionError = failureMessage(context, FailureMapper.from(error)));
    }
  }

  Future<void> _markAllRead(BuildContext context) async {
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await ref.read(notificationRepositoryProvider).markAllRead();
      ref
        ..invalidate(notificationsProvider)
        ..invalidate(unreadNotificationCountProvider);
    } catch (error) {
      if (mounted) {
        setState(
          () => _actionError = failureMessage(
            context,
            FailureMapper.from(error),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: item.isUnread ? const Color(0xFFF0F5FF) : AppColors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: item.isUnread
              ? AppColors.navy
              : AppColors.navy.withValues(alpha: 0.1),
          foregroundColor: item.isUnread ? Colors.white : AppColors.navy,
          child: const Icon(Icons.notifications_outlined, size: 20),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            fontWeight: item.isUnread ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.body != null && item.body!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(item.body!),
            ],
            if (item.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                AddisTime.format(item.createdAt!),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        trailing: item.isUnread
            ? const Icon(Icons.circle, size: 10, color: AppColors.gold)
            : null,
        onTap: onTap,
      ),
    );
  }
}
