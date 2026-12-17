import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/registration/presentation/registration_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/settings/presentation/settings_screen.dart';

class AccountStatusScreen extends ConsumerWidget {
  const AccountStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final kyc = ref.watch(myKycStatusProvider).valueOrNull;
    final reason = kyc?.submission?.decisionReason;
    final message = switch (profile?.status) {
      MemberStatus.needsChanges =>
        'Your registration needs changes. Please review and resubmit.',
      MemberStatus.rejected => context.l10n.accountRejected,
      MemberStatus.suspended => context.l10n.accountSuspended,
      _ => context.l10n.statusUnknown,
    };
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.statusLabel)),
      body: BrandedPageBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 32),
              const Icon(
                Icons.gpp_bad_outlined,
                size: 72,
                color: AppColors.alert,
              ),
              const SizedBox(height: 20),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (reason != null && reason.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '${context.l10n.reason}: $reason',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.slate),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => ref.invalidate(profileProvider),
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n.refreshStatus),
              ),
              if (profile?.status == MemberStatus.rejected) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    await ref.read(authRepositoryProvider).signOut();
                    await ref.read(cacheManagerProvider).wipeAllForLogout();
                    if (context.mounted) context.go('/register');
                  },
                  child: const Text('Start again'),
                ),
              ],
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  await ref.read(authRepositoryProvider).signOut();
                  await ref.read(cacheManagerProvider).wipeAllForLogout();
                  if (context.mounted) context.go('/login');
                },
                child: Text(context.l10n.logout),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => showLanguageDialog(context, ref),
                child: Text(context.l10n.language),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
