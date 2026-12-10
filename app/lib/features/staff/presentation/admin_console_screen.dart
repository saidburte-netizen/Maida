import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';

class AdminConsoleScreen extends ConsumerWidget {
  const AdminConsoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null || !profile.isStaff) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.staffDashboard)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(context.l10n.accessDenied, textAlign: TextAlign.center),
          ),
        ),
      );
    }
    final modules = <_AdminModule>[
      _AdminModule(
        icon: Icons.savings_outlined,
        title: context.l10n.shareOperations,
        subtitle: context.l10n.shareOperationsSubtitle,
        route: '/staff/shares',
      ),
      if (profile.canTreasurer || profile.canBoardChair)
        _AdminModule(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Cash & Shares',
          subtitle: 'Pooled cash, add shares, and share price',
          route: '/staff',
        ),
      if (profile.canBoardChair || profile.canTreasurer)
        _AdminModule(
          icon: Icons.pie_chart_outline,
          title: 'Profit Distribution',
          subtitle: 'Record shares, distribute annual profit, export report',
          route: '/admin/profit-distribution',
        ),
      if (profile.canSecretary)
        _AdminModule(
          icon: Icons.verified_user_outlined,
          title: context.l10n.kycReviews,
          subtitle: context.l10n.kycReviewsSubtitle,
          route: '/admin/kyc',
        ),
      if (profile.canSecretary)
        _AdminModule(
          icon: Icons.school_outlined,
          title: context.l10n.courseManagement,
          subtitle: context.l10n.courseManagementSubtitle,
          route: '/admin/courses',
        ),
      if (profile.canSecretary ||
          profile.canBoardChair ||
          profile.canControlCommittee)
        _AdminModule(
          icon: Icons.campaign_outlined,
          title: context.l10n.announcementManagement,
          subtitle: context.l10n.announcementManagementSubtitle,
          route: '/admin/announcements',
        ),
      if (profile.canTreasurer ||
          profile.canBoardChair ||
          profile.canControlCommittee)
        _AdminModule(
          icon: Icons.account_balance_outlined,
          title: context.l10n.liquidityPools,
          subtitle: context.l10n.liquidityPoolsSubtitle,
          route: '/admin/pools',
        ),
      if (profile.canTreasurer ||
          profile.canBoardChair ||
          profile.canControlCommittee)
        _AdminModule(
          icon: Icons.verified_outlined,
          title: context.l10n.annualResults,
          subtitle: context.l10n.annualResultsSubtitle,
          route: '/admin/annual-results',
        ),
      if (profile.canBoardChair || profile.canControlCommittee)
        _AdminModule(
          icon: Icons.groups_outlined,
          title: context.l10n.staffManagement,
          subtitle: context.l10n.staffManagementSubtitle,
          route: '/admin/staff',
        ),
      if (profile.canBoardChair || profile.canControlCommittee)
        _AdminModule(
          icon: Icons.insights_outlined,
          title: context.l10n.staffPerformance,
          subtitle: context.l10n.staffPerformanceSubtitle,
          route: '/admin/performance',
        ),
      if (profile.canBoardChair || profile.canControlCommittee)
        _AdminModule(
          icon: Icons.history,
          title: context.l10n.auditLog,
          subtitle: context.l10n.auditLogSubtitle,
          route: '/admin/audit',
        ),
      if (profile.hasRole(StaffRole.admin))
        _AdminModule(
          icon: Icons.tune,
          title: context.l10n.adminSettings,
          subtitle: context.l10n.adminSettingsSubtitle,
          route: '/admin/settings',
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.staffDashboard),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: () => ref.invalidate(profileProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(profileProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: AppColors.navy,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.navy,
                        child: Text(
                          profile.fullName.isEmpty
                              ? 'S'
                              : profile.fullName[0].toUpperCase(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.fullName,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              profile.roles
                                  .where((role) => role != StaffRole.member)
                                  .map(roleLabel)
                                  .join(' · '),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.adminModules,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              for (final module in modules) ...[
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.navy.withValues(alpha: 0.1),
                      foregroundColor: AppColors.navy,
                      child: Icon(module.icon),
                    ),
                    title: Text(module.title),
                    subtitle: Text(module.subtitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(module.route),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminModule {
  const _AdminModule({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
}

String roleLabel(StaffRole role) {
  return switch (role) {
    StaffRole.secretary => 'Secretary',
    StaffRole.treasurer => 'Treasurer',
    StaffRole.boardChair => 'Board chair',
    StaffRole.controlCommittee => 'Control committee',
    StaffRole.admin => 'Admin',
    StaffRole.member => 'Member',
  };
}
