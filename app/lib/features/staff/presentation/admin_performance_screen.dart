import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class AdminPerformanceScreen extends ConsumerWidget {
  const AdminPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null ||
        !(profile.canBoardChair || profile.canControlCommittee)) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.staffPerformance)),
        body: Center(child: Text(context.l10n.accessDenied)),
      );
    }
    final performance = ref.watch(staffPerformanceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.staffPerformance),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: () => ref.invalidate(staffPerformanceProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: performance.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async => ref.invalidate(staffPerformanceProvider),
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 60),
                            const Icon(Icons.insights_outlined, size: 56),
                            const SizedBox(height: 12),
                            Text(
                              context.l10n.noStaff,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _PerformanceCard(
                            item: items[index],
                          ),
                        ),
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(staffPerformanceProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({required this.item});

  final StaffPerformance item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.navy.withValues(alpha: 0.1),
                  foregroundColor: AppColors.navy,
                  child: const Icon(Icons.person_outline),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        item.roles.join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Metric(
                  label: context.l10n.kycReviewed,
                  value: '${item.kycReviewed}',
                ),
                _Metric(
                  label: context.l10n.kycApprovedLabel,
                  value: '${item.kycApproved}',
                ),
                _Metric(
                  label: context.l10n.kycTurnaround,
                  value: item.kycAvgTurnaroundMinutes == null
                      ? '-'
                      : '${item.kycAvgTurnaroundMinutes!.toStringAsFixed(0)}m',
                ),
                _Metric(
                  label: context.l10n.membersReviewed,
                  value: '${item.membersReviewed}',
                ),
                _Metric(
                  label: context.l10n.shareRequestsDecided,
                  value: '${item.shareRequestsDecided}',
                ),
                _Metric(
                  label: context.l10n.approvalsDecided,
                  value: '${item.approvalsDecided}',
                ),
                _Metric(
                  label: context.l10n.enrollmentsDecided,
                  value: '${item.enrollmentsDecided}',
                ),
                _Metric(
                  label: context.l10n.auditActions,
                  value: '${item.auditActions}',
                ),
              ],
            ),
            if (item.lastActiveAt != null) ...[
              const SizedBox(height: 8),
              Text(
                '${context.l10n.lastActive}: ${AddisTime.format(item.lastActiveAt!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FC),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
