import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:maida_sacco/core/config/app_config.dart';
import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'account_deletion_providers.dart';
import 'account_deletion_status_text.dart';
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

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _deletionBusy = false;
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final settings = ref.watch(settingsControllerProvider).valueOrNull;
    final deletionRequests = ref.watch(myAccountDeletionRequestsProvider);
    final config = AppConfig.fromEnvironment();
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.settings),
      ),
      body: BrandedPageBackground(
        child: SafeArea(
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
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: profile == null
                          ? null
                          : () => _editProfile(profile),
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
                      onTap: _deletionBusy ? null : _showDataDeletion,
                    ),
                    deletionRequests.when(
                      data: (items) => items.isEmpty
                          ? const SizedBox.shrink()
                          : Column(
                              children: [
                                const Divider(height: 1),
                                for (final request in items)
                                  ListTile(
                                    leading: const Icon(Icons.pending_actions),
                                    title: Text(
                                      context.l10n.accountDeletionStatus,
                                    ),
                                    subtitle: Text(
                                      accountDeletionStatusText(
                                        context,
                                        request.status,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                      loading: () => const Padding(
                        padding: EdgeInsets.all(16),
                        child: ShimmerBox(height: 48),
                      ),
                      error: (error, _) => AppErrorView(
                        error: error,
                        onRetry: () =>
                            ref.invalidate(myAccountDeletionRequestsProvider),
                      ),
                    ),
                  ],
                ),
              ),
              if (profile?.roles.contains(StaffRole.admin) ?? false) ...[
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: const Text('Manage shares'),
                    subtitle: const Text(
                      'Cash, shares, price, certificates, courses',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/manage-shares'),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text(context.l10n.privacyPolicy),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () => _openWebLink(
                        config.privacyUrl,
                        context.l10n.policyLinkUnavailable,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(context.l10n.accountDeletionPage),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () => _openWebLink(
                        config.deleteUrl,
                        context.l10n.policyLinkUnavailable,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.support_agent_outlined),
                      title: Text(context.l10n.contactSupport),
                      onTap: () => _contactSupport(config.supportEmail),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.lock_outline),
                      title: Text(context.l10n.changePassword),
                      onTap: _changePassword,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(context.l10n.aboutApp),
                      subtitle: FutureBuilder<PackageInfo>(
                        future: _packageInfo,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Text(context.l10n.appInfoUnavailable);
                          }
                          if (!snapshot.hasData) {
                            return Text(context.l10n.loading);
                          }
                          final info = snapshot.data!;
                          return Text(
                            context.l10n.appVersion(
                              '${info.version}+${info.buildNumber}',
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.alert),
                  title: Text(context.l10n.logout),
                  onTap: () => _confirmLogout(context, ref),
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

  Future<void> _editProfile(MemberProfile profile) async {
    final controllers = {
      'name': TextEditingController(text: profile.fullName),
      'email': TextEditingController(text: profile.email ?? ''),
      'town': TextEditingController(text: profile.town ?? ''),
      'occupation': TextEditingController(text: profile.occupation ?? ''),
    };
    final formKey = GlobalKey<FormState>();
    bool isNotEmpty(String? value) => (value ?? '').trim().isNotEmpty;
    try {
      final saved = await showDialog<bool>(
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
                    controller: controllers['name'],
                    decoration: InputDecoration(
                      labelText: context.l10n.fullName,
                    ),
                    validator: (value) =>
                        isNotEmpty(value) ? null : context.l10n.requiredField,
                  ),
                  TextFormField(
                    controller: controllers['email'],
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: context.l10n.emailLabel,
                    ),
                    validator: (value) {
                      if (!isNotEmpty(value)) {
                        return context.l10n.requiredField;
                      }
                      return (value ?? '').contains('@')
                          ? null
                          : context.l10n.invalidEmail;
                    },
                  ),
                  TextFormField(
                    controller: controllers['town'],
                    decoration: InputDecoration(labelText: context.l10n.town),
                    validator: (value) =>
                        isNotEmpty(value) ? null : context.l10n.requiredField,
                  ),
                  TextFormField(
                    controller: controllers['occupation'],
                    decoration: InputDecoration(
                      labelText: context.l10n.occupation,
                    ),
                    validator: (value) =>
                        isNotEmpty(value) ? null : context.l10n.requiredField,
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
              child: Text(context.l10n.saveProfile),
            ),
          ],
        ),
      );
      if (saved != true || !mounted) return;

      await ref
          .read(profileRepositoryProvider)
          .updateMyProfile(
            fullName: controllers['name']!.text.trim(),
            email: controllers['email']!.text.trim(),
            town: controllers['town']!.text.trim(),
            occupation: controllers['occupation']!.text.trim(),
          );
      ref.invalidate(profileProvider);
      if (mounted) _showMessage(context.l10n.profileSaved);
    } catch (error) {
      if (mounted) {
        _showMessage(failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final password = TextEditingController();
    final confirmation = TextEditingController();
    final formKey = GlobalKey<FormState>();
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.changePassword),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: current,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.currentPassword,
                    ),
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : context.l10n.passwordTooShort,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.newPassword,
                    ),
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : context.l10n.passwordTooShort,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmation,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.confirmPassword,
                    ),
                    validator: (value) => value == password.text
                        ? null
                        : context.l10n.passwordMismatch,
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
              child: Text(context.l10n.changePassword),
            ),
          ],
        ),
      );
      if (saved != true || !mounted) return;
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: current.text,
            newPassword: password.text,
          );
      if (mounted) _showMessage(context.l10n.passwordChanged);
    } catch (error) {
      if (mounted) {
        _showMessage(failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      current.dispose();
      password.dispose();
      confirmation.dispose();
    }
  }

  Future<void> _showDataDeletion() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.accountDeletionConfirm),
        content: SingleChildScrollView(
          child: Text(
            '${context.l10n.dataDeletionBody}\n\n${context.l10n.dataDeletionRetained}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.requestDataDeletion),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletionBusy = true);
    try {
      await ref.read(accountDeletionRepositoryProvider).requestDeletion();
      ref.invalidate(myAccountDeletionRequestsProvider);
      if (mounted) _showMessage(context.l10n.accountDeletionSubmitted);
    } catch (error) {
      if (mounted) {
        _showMessage(failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _deletionBusy = false);
    }
  }

  Future<void> _openWebLink(String value, String missingMessage) async {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      _showMessage(missingMessage);
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _showMessage(context.l10n.linkOpenFailed);
    } on PlatformException {
      if (mounted) _showMessage(context.l10n.linkOpenFailed);
    }
  }

  Future<void> _contactSupport(String email) async {
    if (email.trim().isEmpty) {
      _showMessage(context.l10n.supportNotConfigured);
      return;
    }
    try {
      final opened = await launchUrl(
        Uri(scheme: 'mailto', path: email.trim()),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showMessage(context.l10n.linkOpenFailed);
    } on PlatformException {
      if (mounted) _showMessage(context.l10n.linkOpenFailed);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
