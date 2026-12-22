import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/features/app_update/domain/app_requirements.dart';
import 'package:maida_sacco/features/app_update/presentation/app_update_providers.dart';

class UpdateRequiredScreen extends ConsumerStatefulWidget {
  const UpdateRequiredScreen({super.key});

  @override
  ConsumerState<UpdateRequiredScreen> createState() =>
      _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends ConsumerState<UpdateRequiredScreen> {
  bool _busy = false;

  Future<bool> _tryPlayUpdate() async {
    if (!Platform.isAndroid) return false;
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return false;
      }
      if (info.immediateUpdateAllowed) {
        final result = await InAppUpdate.performImmediateUpdate();
        return result == AppUpdateResult.success;
      }
      if (info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result != AppUpdateResult.success) return false;
        final downloaded = Completer<void>();
        late final StreamSubscription<InstallStatus> sub;
        sub = InAppUpdate.installUpdateListener.listen((status) {
          if (status == InstallStatus.downloaded && !downloaded.isCompleted) {
            downloaded.complete();
          } else if ((status == InstallStatus.failed ||
                  status == InstallStatus.canceled) &&
              !downloaded.isCompleted) {
            downloaded.completeError(StateError('Play update failed'));
          }
        });
        try {
          await downloaded.future.timeout(const Duration(minutes: 10));
          await InAppUpdate.completeFlexibleUpdate();
        } finally {
          await sub.cancel();
        }
        return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  Future<void> _openStore() async {
    final requirements =
        ref.read(appRequirementsProvider).valueOrNull ??
        const AppRequirements(minBuild: 0, storeUrl: '');
    final uri = Uri.parse(requirements.effectiveStoreUrl);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the app store link.')),
      );
    }
  }

  Future<void> _update() async {
    if (_busy) return;
    setState(() => _busy = true);
    final played = await _tryPlayUpdate();
    if (!played && mounted) await _openStore();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final requirements = ref.watch(appRequirementsProvider).valueOrNull;
    final minBuild = requirements?.minBuild ?? 0;
    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.system_update_alt_rounded,
                  color: AppColors.gold,
                  size: 72,
                ),
                const SizedBox(height: 20),
                Text(
                  'Update required',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'A newer version of Maida SACCO is required to continue. '
                  'Please update the app from the store.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.86),
                  ),
                ),
                if (minBuild > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Minimum required build: $minBuild',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('update-required-button'),
                    onPressed: _busy ? null : _update,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.navyDeep,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(_busy ? 'Opening store…' : 'Update now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
