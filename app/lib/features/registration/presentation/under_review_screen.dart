import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/registration/domain/kyc_submission_status.dart';
import 'package:maida_sacco/features/registration/presentation/registration_providers.dart';

class UnderReviewScreen extends ConsumerWidget {
  const UnderReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final kycStatus = ref.watch(latestKycStatusProvider);
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.underReviewTitle),
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref
                ..invalidate(profileProvider)
                ..invalidate(latestKycStatusProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 32),
                const Icon(
                  Icons.hourglass_top_rounded,
                  size: 72,
                  color: AppColors.darkGold,
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.underReviewTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.underReviewBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppColors.slate),
                ),
                const SizedBox(height: 24),
                profile.when(
                  data: (value) => Card(
                    child: Column(
                      children: [
                        if (value != null) ...[
                          ListTile(
                            leading: const Icon(
                              Icons.confirmation_number_outlined,
                            ),
                            title: Text(context.l10n.memberNoLabel),
                            trailing: Text(value.memberNo),
                          ),
                          ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text(context.l10n.fullName),
                            trailing: Text(value.fullName),
                          ),
                          ListTile(
                            leading: const Icon(Icons.verified_user_outlined),
                            title: Text(context.l10n.statusLabel),
                            trailing: Text(_statusLabel(context, value.status)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Text(
                    context.l10n.loadFailed,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
                  ),
                ),
                const SizedBox(height: 16),
                _kycStatusCard(context, kycStatus),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () {
                    ref
                      ..invalidate(profileProvider)
                      ..invalidate(latestKycStatusProvider);
                  },
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.refreshStatus),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kycStatusCard(
    BuildContext context,
    AsyncValue<KycSubmissionStatus?> status,
  ) {
    return status.when(
      data: (submission) {
        if (submission == null) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(context.l10n.kycStatusUnavailable),
            ),
          );
        }
        final statusLabel = _kycStatusLabel(context, submission.status);
        final decisionReason = submission.decisionReason;
        final documentByType = {
          for (final document in submission.latestDocuments)
            document.type: document,
        };
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.kycReviewTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _timelineRow(
                  context,
                  icon: Icons.check_circle_outline,
                  label: context.l10n.kycSubmitted,
                  value: submission.submittedAt == null
                      ? null
                      : _formatDate(context, submission.submittedAt!),
                ),
                _timelineRow(
                  context,
                  icon: switch (submission.status) {
                    'submitted' || 'in_review' => Icons.radio_button_checked,
                    'approved' || 'rejected' => Icons.check_circle_outline,
                    _ => Icons.circle_outlined,
                  },
                  label: statusLabel,
                  value: submission.decidedAt == null
                      ? null
                      : _formatDate(context, submission.decidedAt!),
                ),
                if (decisionReason != null && decisionReason.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${context.l10n.reason}: $decisionReason',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
                  ),
                ],
                const Divider(height: 24),
                for (final (type, title) in [
                  ('id_front', context.l10n.idFront),
                  ('id_back', context.l10n.idBack),
                  ('liveness_selfie', context.l10n.livenessSelfie),
                ])
                  if (documentByType[type] case final document?) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(title),
                      trailing: Chip(
                        label: Text(
                          _kycDocumentStatusLabel(context, document.status),
                        ),
                      ),
                      subtitle: _reasonText(document.rejectReason),
                    ),
                  ],
              ],
            ),
          ),
        );
      },
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, stackTrace) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            context.l10n.loadFailed,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.alert),
          ),
        ),
      ),
    );
  }

  Widget _timelineRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? value,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.darkGold),
      title: Text(label),
      subtitle: value == null ? null : Text(value),
    );
  }

  String _formatDate(BuildContext context, DateTime value) {
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).add_jm().format(value.toLocal());
  }

  Widget? _reasonText(String? reason) {
    if (reason == null || reason.isEmpty) return null;
    return Text(reason);
  }

  String _kycStatusLabel(BuildContext context, String status) {
    return switch (status) {
      'submitted' => context.l10n.underReviewTitle,
      'in_review' => context.l10n.kycInReview,
      'needs_changes' => context.l10n.kycNeedsChanges,
      'approved' => context.l10n.approvedStatus,
      'rejected' => context.l10n.rejectedStatus,
      'withdrawn' => context.l10n.statusUnknown,
      _ => context.l10n.pendingStatus,
    };
  }

  String _kycDocumentStatusLabel(BuildContext context, String status) {
    return switch (status) {
      'approved' => context.l10n.approvedStatus,
      'rejected' => context.l10n.rejectedStatus,
      _ => context.l10n.pendingStatus,
    };
  }

  static String _statusLabel(BuildContext context, MemberStatus status) {
    return switch (status) {
      MemberStatus.draft => context.l10n.profileTitle,
      MemberStatus.pendingReview => context.l10n.underReviewTitle,
      MemberStatus.needsChanges => context.l10n.statusNeedsChanges,
      MemberStatus.verified => context.l10n.approvedStatus,
      MemberStatus.rejected => context.l10n.rejectedStatus,
      MemberStatus.suspended => context.l10n.accountSuspended,
      MemberStatus.unknown => context.l10n.statusUnknown,
    };
  }
}
