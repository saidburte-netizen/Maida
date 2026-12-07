import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'settings_controller.dart';

Future<void> showLanguageDialog(BuildContext context, WidgetRef ref) async {
  final current =
      ref.read(settingsControllerProvider).valueOrNull?.locale.languageCode ??
      'en';
  final selected = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(context.l10n.languageTitle),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (value) => Navigator.of(context).pop(value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final locale in supportedAppLocales)
                RadioListTile<String>(
                  value: locale.languageCode,
                  title: Text(localeName(locale)),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected != null) {
    await ref
        .read(settingsControllerProvider.notifier)
        .setLanguage(Locale(selected));
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final settings = ref.watch(settingsControllerProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.settings),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(profile?.fullName ?? context.l10n.profile),
                    subtitle: Text(
                      [
                        if (profile != null) profile.memberNo,
                        if (profile != null) profile.phone ?? '',
                      ].where((value) => value.isNotEmpty).join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: profile == null
                        ? null
                        : () => _showProfile(context, profile),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.translate),
                    title: Text(context.l10n.language),
                    subtitle: Text(
                      localeName(settings?.locale ?? const Locale('en')),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showLanguageDialog(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: AppColors.alert,
                    ),
                    title: Text(context.l10n.requestDataDeletion),
                    onTap: () => _showDataDeletion(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.alert),
                    title: Text(context.l10n.logout),
                    onTap: () => _confirmLogout(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                context.l10n.slogan,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.darkGold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.logoutConfirm),
        content: Text(context.l10n.confirmLogoutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authRepositoryProvider).signOut();
    await ref.read(cacheManagerProvider).wipeAllForLogout();
    ref.invalidate(profileProvider);
    if (context.mounted) context.go('/login');
  }

  static Future<void> _showProfile(
    BuildContext context,
    MemberProfile profile,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.profile),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${context.l10n.fullName}: ${profile.fullName}'),
            const SizedBox(height: 6),
            Text('${context.l10n.memberNoLabel}: ${profile.memberNo}'),
            if (profile.phone != null) ...[
              const SizedBox(height: 6),
              Text('${context.l10n.phoneNumber}: ${profile.phone}'),
            ],
            if (profile.town != null) ...[
              const SizedBox(height: 6),
              Text('${context.l10n.townLabel}: ${profile.town}'),
            ],
            if (profile.occupation != null) ...[
              const SizedBox(height: 6),
              Text('${context.l10n.occupationLabel}: ${profile.occupation}'),
            ],
            if (profile.createdAt != null) ...[
              const SizedBox(height: 6),
              Text(
                context.l10n.memberSince(AddisTime.format(profile.createdAt!)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
  }

  static Future<void> _showDataDeletion(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.requestDataDeletion),
        content: Text(
          '${context.l10n.dataDeletionBody}\n\n${context.l10n.dataDeletionUnavailable}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
  }
}
