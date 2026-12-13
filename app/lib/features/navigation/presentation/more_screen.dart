import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/notifications/presentation/notification_providers.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final unread = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
    final offline = ref.watch(isOfflineProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.more)),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref
                    ..invalidate(profileProvider)
                    ..invalidate(unreadNotificationCountProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (profile != null)
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            child: Text(
                              profile.fullName.isEmpty
                                  ? 'M'
                                  : profile.fullName[0].toUpperCase(),
                            ),
                          ),
                          title: Text(profile.fullName),
                          subtitle: Text(
                            [
                              profile.memberNo,
                              if (profile.phone != null) profile.phone!,
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/settings'),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.memberServices,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    _ServiceTile(
                      icon: Icons.verified_user_outlined,
                      title: context.l10n.kycTitle,
                      subtitle: context.l10n.kycSubtitle,
                      onTap: () => context.push('/kyc'),
                    ),
                    _ServiceTile(
                      icon: Icons.school_outlined,
                      title: context.l10n.coursesTitle,
                      subtitle: context.l10n.coursesSubtitle,
                      onTap: () => context.push('/courses'),
                    ),
                    _ServiceTile(
                      icon: Icons.campaign_outlined,
                      title: context.l10n.announcementsTitle,
                      subtitle: context.l10n.announcementsSubtitle,
                      onTap: () => context.push('/announcements'),
                    ),
                    _ServiceTile(
                      icon: Icons.notifications_outlined,
                      title: context.l10n.notificationsTitle,
                      subtitle: unread > 0
                          ? context.l10n.unreadNotifications(unread)
                          : context.l10n.notificationsSubtitle,
                      badge: unread,
                      onTap: () => context.push('/notifications'),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: Icon(
                          offline ? Icons.cloud_off : Icons.cloud_done_outlined,
                          color: offline ? AppColors.darkGold : AppColors.navy,
                        ),
                        title: Text(
                          offline
                              ? context.l10n.offlineBanner
                              : context.l10n.allCaughtUp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.navy),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge > 0)
              Badge(
                label: Text('$badge'),
                child: const Icon(Icons.notifications_active_outlined),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
