import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/auth/presentation/login_screen.dart';
import 'package:maida_sacco/features/announcements/presentation/announcements_screen.dart';
import 'package:maida_sacco/features/announcements/presentation/admin_announcements_screen.dart';
import 'package:maida_sacco/features/courses/presentation/courses_screen.dart';
import 'package:maida_sacco/features/courses/presentation/admin_courses_screen.dart';
import 'package:maida_sacco/features/kyc/presentation/kyc_screen.dart';
import 'package:maida_sacco/features/kyc/presentation/admin_kyc_screen.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_screen.dart';
import 'package:maida_sacco/features/my_shares/presentation/request_purchase_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/language_picker_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/onboarding_screen.dart';
import 'package:maida_sacco/features/navigation/presentation/more_screen.dart';
import 'package:maida_sacco/features/notifications/presentation/notifications_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/splash_screen.dart';
import 'package:maida_sacco/features/pools/presentation/admin_pools_screen.dart';
import 'package:maida_sacco/features/registration/presentation/account_status_screen.dart';
import 'package:maida_sacco/features/registration/presentation/registration_screen.dart';
import 'package:maida_sacco/features/registration/presentation/under_review_screen.dart';
import 'package:maida_sacco/features/settings/presentation/settings_controller.dart';
import 'package:maida_sacco/features/settings/presentation/change_password_screen.dart';
import 'package:maida_sacco/features/settings/presentation/settings_screen.dart';
import 'package:maida_sacco/features/share_state/presentation/home_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_console_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_performance_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_audit_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_settings_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_staff_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_screen.dart';
import 'package:maida_sacco/features/valuation/presentation/admin_annual_results_screen.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final settings = ref.watch(settingsControllerProvider).valueOrNull;
  final auth = ref.watch(authStateProvider);
  final profile = ref.watch(profileProvider);
  final signedIn = auth.valueOrNull != null;
  final currentProfile = profile.valueOrNull;
  final isStaff = currentProfile?.isStaff ?? false;

  return GoRouter(
    initialLocation: '/splash',
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: Text(context.l10n.appTitle)),
      body: Center(child: Text(context.l10n.loadFailed)),
    ),
    redirect: (context, state) {
      if (settings == null) return null;
      return resolveRedirect(
        location: state.matchedLocation,
        signedIn: signedIn,
        profile: currentProfile,
        profileLoading: profile.isLoading,
        languageChosen: settings.languageChosen,
        onboardingSeen: settings.onboardingSeen,
      );
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(
        path: '/language',
        builder: (_, __) => const LanguagePickerScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegistrationScreen(),
      ),
      GoRoute(
        path: '/under-review',
        builder: (_, __) => const UnderReviewScreen(),
      ),
      GoRoute(
        path: '/account-status',
        builder: (_, __) => const AccountStatusScreen(),
      ),
      GoRoute(path: '/kyc', builder: (_, __) => const KycScreen()),
      GoRoute(path: '/courses', builder: (_, __) => const CoursesScreen()),
      GoRoute(
        path: '/announcements',
        builder: (_, __) => const AnnouncementsScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (_, __) => const ChangePasswordScreen(),
      ),
      GoRoute(path: '/admin/kyc', builder: (_, __) => const AdminKycScreen()),
      GoRoute(
        path: '/admin/courses',
        builder: (_, __) => const AdminCoursesScreen(),
      ),
      GoRoute(
        path: '/admin/announcements',
        builder: (_, __) => const AdminAnnouncementsScreen(),
      ),
      GoRoute(
        path: '/admin/pools',
        builder: (_, __) => const AdminPoolsScreen(),
      ),
      GoRoute(
        path: '/admin/staff',
        builder: (_, __) => const AdminStaffScreen(),
      ),
      GoRoute(
        path: '/admin/performance',
        builder: (_, __) => const AdminPerformanceScreen(),
      ),
      GoRoute(
        path: '/admin/annual-results',
        builder: (_, __) => const AdminAnnualResultsScreen(),
      ),
      GoRoute(
        path: '/admin/audit',
        builder: (_, __) => const AdminAuditScreen(),
      ),
      GoRoute(
        path: '/admin/settings',
        builder: (_, __) => const AdminSettingsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MemberShell(navigationShell: navigationShell, showStaff: isStaff),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-shares',
                builder: (_, __) => const MySharesScreen(),
              ),
              GoRoute(
                path: 'request',
                builder: (_, __) => const RequestPurchaseScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/more', builder: (_, __) => const MoreScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, __) => const SettingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/staff',
                builder: (_, __) => const AdminConsoleScreen(),
              ),
              GoRoute(path: 'shares', builder: (_, __) => const StaffScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});

String? resolveRedirect({
  required String location,
  required bool signedIn,
  required MemberProfile? profile,
  required bool profileLoading,
  required bool languageChosen,
  required bool onboardingSeen,
}) {
  const splash = '/splash';
  const language = '/language';
  const onboarding = '/onboarding';
  const login = '/login';
  const register = '/register';
  const underReview = '/under-review';
  const accountStatus = '/account-status';
  const home = '/home';

  if (!signedIn) {
    if (location == splash) return null;
    if (!languageChosen && location != language) return language;
    if (!onboardingSeen && location != onboarding && location != language) {
      return onboarding;
    }
    const publicRoutes = {language, onboarding, login, register, splash};
    if (publicRoutes.contains(location)) return null;
    return login;
  }

  if (!languageChosen && location != language && location != splash)
    return language;
  if (profileLoading && profile == null) return null;
  final current = profile;
  if (current == null) return null;

  if (current.isStaff) {
    if (location.startsWith('/staff') || location.startsWith('/admin')) {
      return null;
    }
    const preAuthRoutes = {
      splash,
      language,
      onboarding,
      login,
      register,
      underReview,
      accountStatus,
    };
    if (preAuthRoutes.contains(location)) return home;
    return null;
  }

  final status = current.status;
  if (status == MemberStatus.draft) {
    if (location == register || location == splash) return null;
    return register;
  }
  if (status == MemberStatus.pendingReview) {
    if (location == underReview || location == splash || location == '/kyc') {
      return null;
    }
    return underReview;
  }
  if (status == MemberStatus.rejected) {
    if (location == accountStatus || location == splash || location == '/kyc') {
      return null;
    }
    return accountStatus;
  }
  if (status == MemberStatus.suspended) {
    if (location == accountStatus || location == splash) return null;
    return accountStatus;
  }
  if (status == MemberStatus.verified) {
    if (location.startsWith('/staff') && !current.isStaff) return home;
    if (location.startsWith('/admin') && !current.isStaff) return home;
    const preAuthRoutes = {
      splash,
      language,
      onboarding,
      login,
      register,
      underReview,
      accountStatus,
    };
    if (preAuthRoutes.contains(location)) return home;
  }
  return null;
}

class MemberShell extends StatelessWidget {
  const MemberShell({
    required this.navigationShell,
    required this.showStaff,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final bool showStaff;

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;
    final items = <BottomNavigationBarItem>[
      BottomNavigationBarItem(
        icon: const Icon(Icons.home_outlined),
        activeIcon: const Icon(Icons.home),
        label: context.l10n.dashboard,
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.savings_outlined),
        activeIcon: const Icon(Icons.savings),
        label: context.l10n.myShares,
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.grid_view_outlined),
        activeIcon: const Icon(Icons.grid_view),
        label: context.l10n.more,
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.settings_outlined),
        activeIcon: const Icon(Icons.settings),
        label: context.l10n.settings,
      ),
      if (showStaff)
        BottomNavigationBarItem(
          icon: const Icon(Icons.admin_panel_settings_outlined),
          activeIcon: const Icon(Icons.admin_panel_settings),
          label: context.l10n.staffDashboard,
        ),
    ];
    final safeIndex = index >= items.length ? 0 : index;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (next) => navigationShell.goBranch(
          next,
          initialLocation: next == navigationShell.currentIndex,
        ),
        destinations: items
            .map(
              (item) => NavigationDestination(
                icon: item.icon,
                selectedIcon: item.activeIcon,
                label: item.label ?? '',
              ),
            )
            .toList(),
      ),
    );
  }
}
