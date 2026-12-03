import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/domain/member_profile.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../share_state/presentation/share_state_providers.dart';
import '../../settings/presentation/settings_screen.dart';

class AccountStatusScreen extends ConsumerWidget {
  const AccountStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final message = switch (profile?.status) {
      MemberStatus.rejected => context.l10n.accountRejected,
      MemberStatus.suspended => context.l10n.accountSuspended,
      _ => context.l10n.statusUnknown,
    };
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.statusLabel)),
      body: SafeArea(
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
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => ref.invalidate(profileProvider),
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.refreshStatus),
            ),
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
    );
  }
}
