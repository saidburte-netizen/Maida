import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/errors/failure_l10n.dart';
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
      appBar: AppBar(title: Text(context.l10n.settings)),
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
                        : () => _showProfile(context, ref, profile),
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
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset),
                    title: Text(context.l10n.changePassword),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/change-password'),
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
                      Icons.devices_outlined,
                      color: AppColors.alert,
                    ),
                    title: Text(context.l10n.signOutEverywhere),
                    onTap: () => _confirmSignOutEverywhere(context, ref),
                  ),
                  const Divider(height: 1),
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
    WidgetRef ref,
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
            if (profile.email != null) ...[
              const SizedBox(height: 6),
              Text('${context.l10n.emailLabel}: ${profile.email}'),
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
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _editProfile(context, ref, profile);
            },
            child: Text(context.l10n.editProfile),
          ),
        ],
      ),
    );
  }

  static Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    MemberProfile profile,
  ) async {
    final formKey = GlobalKey<FormState>();
    final fullName = TextEditingController(text: profile.fullName);
    final email = TextEditingController(text: profile.email);
    final town = TextEditingController(text: profile.town);
    final occupation = TextEditingController(text: profile.occupation);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.editProfile),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: fullName,
                  decoration: InputDecoration(labelText: context.l10n.fullName),
                  validator: (value) => (value?.trim().length ?? 0) < 2
                      ? context.l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: context.l10n.emailOptional,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: town,
                  decoration: InputDecoration(labelText: context.l10n.town),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: occupation,
                  decoration: InputDecoration(
                    labelText: context.l10n.occupation,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop(true);
              }
            },
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
    if (result != true) {
      fullName.dispose();
      email.dispose();
      town.dispose();
      occupation.dispose();
      return;
    }
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateMyProfile(
            fullName: fullName.text.trim(),
            email: email.text.trim().isEmpty ? null : email.text.trim(),
            town: town.text.trim().isEmpty ? null : town.text.trim(),
            occupation: occupation.text.trim().isEmpty
                ? null
                : occupation.text.trim(),
          );
      ref.invalidate(profileProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.profileUpdated)));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureMessage(context, FailureMapper.from(error))),
            backgroundColor: AppColors.alert,
          ),
        );
      }
    } finally {
      fullName.dispose();
      email.dispose();
      town.dispose();
      occupation.dispose();
    }
  }

  static Future<void> _confirmSignOutEverywhere(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.signOutEverywhere),
        content: Text(context.l10n.signOutEverywhereBody),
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
    await ref.read(authRepositoryProvider).signOutEverywhere();
    await ref.read(cacheManagerProvider).wipeAllForLogout();
    ref.invalidate(profileProvider);
    if (context.mounted) context.go('/login');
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
