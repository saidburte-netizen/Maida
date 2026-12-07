import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';

class UnderReviewScreen extends ConsumerWidget {
  const UnderReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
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
            onRefresh: () async => ref.invalidate(profileProvider),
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
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(profileProvider),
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

  static String _statusLabel(BuildContext context, MemberStatus status) {
    return switch (status) {
      MemberStatus.draft => context.l10n.profileTitle,
      MemberStatus.pendingReview => context.l10n.underReviewTitle,
      MemberStatus.verified => context.l10n.approvedStatus,
      MemberStatus.rejected => context.l10n.rejectedStatus,
      MemberStatus.suspended => context.l10n.accountSuspended,
      MemberStatus.unknown => context.l10n.statusUnknown,
    };
  }
}
