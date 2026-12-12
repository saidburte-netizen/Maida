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
        appBar: AppBar(title: Text('Administration')),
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
        icon: Icons.dashboard_outlined,
        title: 'Overview',
        subtitle: 'Share operations overview',
        route: '/staff',
      ),
      if (profile.canTreasurer)
        _AdminModule(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Cash and pooling',
          subtitle: 'Add cash and view pooled cash / ledger',
          route: '/settings/manage-shares/cash',
        ),
      if (profile.canBoardChair)
        _AdminModule(
          icon: Icons.savings_outlined,
          title: 'Shares',
          subtitle: 'Add shares and review pending share changes',
          route: '/settings/manage-shares/shares',
        ),
      if (profile.canBoardChair)
        _AdminModule(
          icon: Icons.price_change_outlined,
          title: 'Share price',
          subtitle: 'Published price, preview, and update hours',
          route: '/settings/manage-shares/price',
        ),
      _AdminModule(
        icon: Icons.approval_outlined,
        title: 'Approvals',
        subtitle: 'Review pending approvals',
        route: '/staff',
      ),
      if (profile.canSecretary)
        _AdminModule(
          icon: Icons.verified_user_outlined,
          title: 'KYC reviews',
          subtitle: 'Review member KYC submissions',
          route: '/admin/kyc',
        ),
      if (profile.canSecretary)
        _AdminModule(
          icon: Icons.people_outline,
          title: 'Members',
          subtitle: 'Member queue and records',
          route: '/staff',
        ),
      if (profile.canBoardChair || profile.canControlCommittee)
        _AdminModule(
          icon: Icons.groups_outlined,
          title: 'Staff and roles',
          subtitle: 'Manage staff roles',
          route: '/admin/staff',
        ),
      if (profile.canSecretary)
        _AdminModule(
          icon: Icons.school_outlined,
          title: 'Courses',
          subtitle: 'Manage courses and offerings',
          route: '/admin/courses',
        ),
      if (profile.canSecretary ||
          profile.canBoardChair ||
          profile.canControlCommittee)
        _AdminModule(
          icon: Icons.campaign_outlined,
          title: 'Announcements',
          subtitle: 'Publish announcements',
          route: '/admin/announcements',
        ),
      if (profile.canTreasurer ||
          profile.canBoardChair ||
          profile.canControlCommittee)
        _AdminModule(
          icon: Icons.account_balance_outlined,
          title: 'Liquidity pools',
          subtitle: 'Manage liquidity pools',
          route: '/admin/pools',
        ),
      if (profile.canTreasurer ||
          profile.canBoardChair ||
          profile.canControlCommittee)
        _AdminModule(
          icon: Icons.verified_outlined,
          title: 'Annual results',
          subtitle: 'Record annual results',
          route: '/admin/annual-results',
        ),
      if (profile.canBoardChair || profile.canControlCommittee)
        _AdminModule(
          icon: Icons.history,
          title: 'Audit log',
          subtitle: 'View audit entries',
          route: '/admin/audit',
        ),
      if (profile.hasRole(StaffRole.admin))
        _AdminModule(
          icon: Icons.tune,
          title: 'Settings',
          subtitle: 'Admin settings',
          route: '/admin/settings',
        ),
      if (profile.canBoardChair || profile.canTreasurer)
        _AdminModule(
          icon: Icons.pie_chart_outline,
          title: 'Profit Distribution',
          subtitle: 'Record shares, distribute annual profit, export report',
          route: '/settings/manage-shares/profit-distribution',
        ),
    ];

    final drawer = Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(gradient: AppColors.headerGradient),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Admin sections',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            for (final m in modules)
              ListTile(
                leading: Icon(m.icon),
                title: Text(m.title),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push(m.route);
                },
              ),
          ],
        ),
      ),
    );

    final topCards = <_ActionCard>[
      if (profile.canTreasurer)
        _ActionCard(
          icon: Icons.add_card_outlined,
          title: 'Add cash',
          subtitle: 'Record pooled cash entry',
          route: '/settings/manage-shares/cash',
        ),
      if (profile.canBoardChair)
        _ActionCard(
          icon: Icons.add_chart_outlined,
          title: 'Add shares',
          subtitle: 'Request authorized share increase',
          route: '/settings/manage-shares/shares',
        ),
      if (profile.canBoardChair)
        _ActionCard(
          icon: Icons.price_change_outlined,
          title: 'Share price',
          subtitle: 'Set price / publish / update hours',
          route: '/settings/manage-shares/price',
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final content = ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (topCards.isNotEmpty) ...[
              Text(
                'Quick actions',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: topCards
                    .map(
                      (c) => SizedBox(
                        width: wide ? 260 : (constraints.maxWidth - 44) / 2,
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => context.push(c.route),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    c.icon,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    size: 30,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    c.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    c.subtitle,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              'Administration',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final m in modules) _AdminModuleCard(module: m),
          ],
        );

        if (wide) {
          return Scaffold(
            appBar: AppBar(title: Text('Administration')),
            body: Row(
              children: [
                SizedBox(
                  width: 280,
                  child: Material(
                    elevation: 1,
                    child: ListView(
                      children: [
                        const SizedBox(height: 8),
                        for (final m in modules)
                          ListTile(
                            leading: Icon(m.icon),
                            title: Text(m.title),
                            onTap: () => context.push(m.route),
                          ),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text('Administration')),
          drawer: drawer,
          body: content,
        );
      },
    );
  }
}

class _ActionCard {
  const _ActionCard({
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

class _AdminModuleCard extends StatelessWidget {
  const _AdminModuleCard({required this.module});
  final _AdminModule module;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(module.icon),
        ),
        title: Text(
          module.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(module.subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(module.route),
      ),
    );
  }
}
