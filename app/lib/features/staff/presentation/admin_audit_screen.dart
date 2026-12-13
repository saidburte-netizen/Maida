import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class AdminAuditScreen extends ConsumerWidget {
  const AdminAuditScreen({super.key});

  bool _canRead(MemberProfile profile) =>
      profile.hasRole(StaffRole.boardChair) ||
      profile.hasRole(StaffRole.controlCommittee) ||
      profile.hasRole(StaffRole.admin);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null || !_canRead(profile)) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.auditLog)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(context.l10n.accessDenied, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    final entries = ref.watch(auditLogProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.auditLog),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: () => ref.invalidate(auditLogProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: entries.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(auditLogProvider);
                    await ref.read(auditLogProvider.future);
                  },
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.history,
                                      size: 42,
                                      color: AppColors.slate,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      context.l10n.noAuditEntries,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) =>
                              _AuditCard(entry: items[index]),
                        ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(auditLogProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.entry});

  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (entry.entity.isNotEmpty) entry.entity,
      if (entry.actor != null && entry.actor!.isNotEmpty) entry.actor!,
      if (entry.createdAt != null) AddisTime.format(entry.createdAt!),
    ].join(' · ');
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.tint,
          child: Icon(Icons.receipt_long_outlined, color: AppColors.navy),
        ),
        title: Text(entry.action),
        subtitle: details.isEmpty ? null : Text(details),
      ),
    );
  }
}
