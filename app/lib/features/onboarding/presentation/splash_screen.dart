import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/brand_logo.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/settings/presentation/settings_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 900), _navigate);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    final settings = ref.read(settingsControllerProvider).valueOrNull;
    if (settings == null) {
      _timer = Timer(const Duration(milliseconds: 300), _navigate);
      return;
    }
    if (!settings.languageChosen) {
      context.go('/language');
      return;
    }
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) {
      context.go(settings.onboardingSeen ? '/login' : '/onboarding');
      return;
    }
    try {
      final profile = await ref.read(profileProvider.future);
      if (!mounted) return;
      if (profile == null) {
        context.go('/register');
        return;
      }
      switch (profile.status) {
        case MemberStatus.verified:
          context.go('/home');
        case MemberStatus.pendingReview:
          context.go('/under-review');
        case MemberStatus.needsChanges:
          context.go('/needs-changes');
        case MemberStatus.rejected:
        case MemberStatus.suspended:
          context.go('/account-status');
        case MemberStatus.draft:
          context.go('/register');
        case MemberStatus.unknown:
          context.go('/login');
      }
    } catch (_) {
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(size: 156),
                  const SizedBox(height: 24),
                  Text(
                    context.l10n.appTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.headlineLarge?.copyWith(color: AppColors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.slogan,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: AppColors.gold),
                  ),
                  const SizedBox(height: 32),
                  const CircularProgressIndicator(color: AppColors.gold),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
