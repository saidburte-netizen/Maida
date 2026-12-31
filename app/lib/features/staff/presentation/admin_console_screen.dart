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
    if (profile == null || !profile.hasRole(StaffRole.admin)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage shares')),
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
        icon: Icons.swap_horiz,
        title: 'Cash & shares',
        subtitle: 'Cash in sells shares and cash out redeems shares',
        route: '/settings/manage-shares/cash-shares',
      ),
      _AdminModule(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Income / expense adjustment',
        subtitle: 'Raw cash ledger entries — this changes the share price',
        route: '/settings/manage-shares/cash',
      ),
      _AdminModule(
        icon: Icons.savings_outlined,
        title: 'Shares',
        subtitle: 'Authorized/sold/available and share actions',
        route: '/settings/manage-shares/shares',
      ),
      _AdminModule(
        icon: Icons.edit_note_outlined,
        title: context.l10n.adminShareAmountValueTitle,
        subtitle: context.l10n.adminShareAmountValueSubtitle,
        route: '/settings/manage-shares/share-amount-value',
      ),
      _AdminModule(
        icon: Icons.price_change_outlined,
        title: 'Share price & update hours',
        subtitle: 'Published price, preview, and update schedule',
        route: '/settings/manage-shares/price',
      ),
      _AdminModule(
        icon: Icons.show_chart,
        title: 'Share report',
        subtitle: 'Price, pooled cash and sold shares over time',
        route: '/settings/manage-shares/report',
      ),
      _AdminModule(
        icon: Icons.workspace_premium_outlined,
        title: 'Certificates',
        subtitle: 'Share purchase certificates',
        route: '/settings/manage-shares/certificates',
      ),
      _AdminModule(
        icon: Icons.menu_book_outlined,
        title: 'Course files',
        subtitle: 'Upload and manage course materials',
        route: '/settings/manage-shares/course-files',
      ),
      _AdminModule(
        icon: Icons.verified_user_outlined,
        title: 'Approvals / KYC',
        subtitle: 'KYC approvals and pending reviews',
        route: '/settings/manage-shares/approvals',
      ),
      _AdminModule(
        icon: Icons.groups_outlined,
        title: 'Staff & roles',
        subtitle: 'Staff roles and multi-role assignment',
        route: '/settings/manage-shares/staff-roles',
      ),
      _AdminModule(
        icon: Icons.tune,
        title: context.l10n.adminTradeSettingsTitle,
        subtitle: context.l10n.adminTradeSettingsSubtitle,
        route: '/settings/manage-shares/settings',
      ),
      _AdminModule(
        icon: Icons.pie_chart_outline,
        title: 'Profit distribution',
        subtitle: 'Record and approve profit distributions',
        route: '/settings/manage-shares/profit-distribution',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Manage shares')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Admin management',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'All finance and course management actions are admin-only.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final m in modules)
            Card(
              child: ListTile(
                leading: Icon(m.icon, color: AppColors.navy),
                title: Text(m.title),
                subtitle: Text(m.subtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(m.route),
              ),
            ),
        ],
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
