import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/auth/presentation/login_screen.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_screen.dart';
import 'package:maida_sacco/features/my_shares/presentation/request_purchase_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/language_picker_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/onboarding_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/splash_screen.dart';
import 'package:maida_sacco/features/registration/presentation/account_status_screen.dart';
import 'package:maida_sacco/features/registration/presentation/registration_screen.dart';
import 'package:maida_sacco/features/registration/presentation/under_review_screen.dart';
import 'package:maida_sacco/features/settings/presentation/settings_controller.dart';
import 'package:maida_sacco/features/settings/presentation/settings_screen.dart';
import 'package:maida_sacco/features/share_state/presentation/home_screen.dart';
import 'package:maida_sacco/features/share_state/presentation/share_report_screen.dart';
import 'package:maida_sacco/features/courses/presentation/courses_screen.dart';
import 'package:maida_sacco/features/kyc/presentation/kyc_screen.dart';
import 'package:maida_sacco/features/announcements/presentation/announcements_screen.dart';
import 'package:maida_sacco/features/notifications/presentation/notifications_screen.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/market_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/my_trade_requests_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/new_trade_request_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/trade_receipt_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/trade_request_chat_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_settings_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_staff_screen.dart';
import 'package:maida_sacco/features/staff/presentation/staff_screen.dart';
import 'package:maida_sacco/features/staff/presentation/profit_distribution_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_simple_hub_screens.dart';
import 'package:maida_sacco/features/staff/presentation/admin_share_amount_value_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_share_price_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_shares_manage_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_pooling_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_share_exchange_screen.dart';
import 'package:maida_sacco/features/staff/presentation/admin_console_screen.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';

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
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const SplashScreen()),
      ),
      GoRoute(
        path: '/language',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const LanguagePickerScreen()),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const LoginScreen()),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const RegistrationScreen()),
      ),
      GoRoute(
        path: '/under-review',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const UnderReviewScreen()),
      ),
      GoRoute(
        path: '/account-status',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const AccountStatusScreen()),
      ),
      GoRoute(
        path: '/courses',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const CoursesScreen()),
      ),
      GoRoute(
        path: '/kyc',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const KycScreen()),
      ),
      GoRoute(
        path: '/announcements',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const AnnouncementsScreen()),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const NotificationsScreen()),
      ),
      GoRoute(
        path: '/market',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const MarketScreen()),
      ),
      GoRoute(
        path: '/market/request/:type',
        pageBuilder: (context, state) {
          final type = state.pathParameters['type'] == 'sell'
              ? TradeType.sell
              : TradeType.buy;
          return _fadeSlidePage(state, NewTradeRequestScreen(type: type));
        },
      ),
      GoRoute(
        path: '/market/requests',
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const MyTradeRequestsScreen()),
      ),
      GoRoute(
        path: '/market/requests/:id',
        pageBuilder: (context, state) => _fadeSlidePage(
          state,
          TradeRequestChatScreen(requestId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/market/requests/:id/receipt',
        pageBuilder: (context, state) => _fadeSlidePage(
          state,
          TradeReceiptScreen(requestId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/settings/manage-shares',
        redirect: (context, state) {
          final p = ref.read(profileProvider).valueOrNull;
          if (p == null || !p.roles.contains(StaffRole.admin)) return '/home';
          return null;
        },
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const AdminConsoleScreen()),
        routes: [
          GoRoute(
            path: 'report',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const ShareReportScreen()),
          ),
          GoRoute(
            path: 'cash',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminCashPoolingScreen()),
          ),
          GoRoute(
            path: 'cash-shares',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminCashShareExchangeScreen()),
          ),
          GoRoute(
            path: 'shares',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminSharesManageScreen()),
          ),
          GoRoute(
            path: 'share-amount-value',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminShareAmountValueScreen()),
          ),
          GoRoute(
            path: 'price',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminSharePriceScreen()),
          ),
          GoRoute(
            path: 'certificates',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminCertificatesScreen()),
          ),
          GoRoute(
            path: 'course-files',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminCourseFilesScreen()),
          ),
          GoRoute(
            path: 'approvals',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const StaffScreen()),
          ),
          GoRoute(
            path: 'staff-roles',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminStaffScreen()),
          ),
          GoRoute(
            path: 'settings',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const AdminSettingsScreen()),
          ),
          GoRoute(
            path: 'profit-distribution',
            redirect: (context, state) {
              final p = ref.read(profileProvider).valueOrNull;
              if (p == null || !p.roles.contains(StaffRole.admin))
                return '/home';
              return null;
            },
            pageBuilder: (context, state) =>
                _fadeSlidePage(state, const ProfitDistributionScreen()),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MemberShell(navigationShell: navigationShell, showStaff: isStaff),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (context, state) =>
                    _fadeSlidePage(state, const HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-shares',
                pageBuilder: (context, state) =>
                    _fadeSlidePage(state, const MySharesScreen()),
              ),
              GoRoute(
                path: 'request',
                pageBuilder: (context, state) =>
                    _fadeSlidePage(state, const RequestPurchaseScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/staff',
                pageBuilder: (context, state) =>
                    _fadeSlidePage(state, const StaffScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                pageBuilder: (context, state) =>
                    _fadeSlidePage(state, const SettingsScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

CustomTransitionPage<void> _fadeSlidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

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
  const needsChanges = '/needs-changes';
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

  if (profileLoading && profile == null) return null;
  final current = profile;
  if (current == null) return null;

  if (current.isStaff) {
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

  if (!languageChosen && location != language && location != splash) {
    return language;
  }

  final status = current.status;
  if (status == MemberStatus.draft) {
    if (location == register || location == splash) return null;
    return register;
  }
  if (status == MemberStatus.pendingReview) {
    if (location == underReview || location == splash) return null;
    return underReview;
  }
  if (status == MemberStatus.needsChanges) {
    if (location == underReview || location == splash) return null;
    return underReview;
  }
  if (status == MemberStatus.rejected || status == MemberStatus.suspended) {
    if (location == accountStatus || location == splash) return null;
    return accountStatus;
  }
  if (status == MemberStatus.verified) {
    if (location.startsWith('/staff') && !current.isStaff) return home;
    const preAuthRoutes = {
      splash,
      language,
      onboarding,
      login,
      register,
      underReview,
      needsChanges,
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
        activeIcon: _selectedTabIcon(Icons.home),
        label: context.l10n.dashboard,
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.savings_outlined),
        activeIcon: _selectedTabIcon(Icons.savings),
        label: context.l10n.myShares,
      ),
      if (showStaff)
        BottomNavigationBarItem(
          icon: const Icon(Icons.admin_panel_settings_outlined),
          activeIcon: _selectedTabIcon(Icons.admin_panel_settings),
          label: context.l10n.staffDashboard,
        ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.settings_outlined),
        activeIcon: _selectedTabIcon(Icons.settings),
        label: context.l10n.settings,
      ),
    ];
    final branchForItem = showStaff ? const [0, 1, 2, 3] : const [0, 1, 3];
    final selectedItem = branchForItem.indexOf(index);
    final safeIndex = selectedItem == -1 ? 0 : selectedItem;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: PhysicalModel(
        color: AppColors.white,
        elevation: 8,
        shadowColor: AppColors.navy.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: NavigationBar(
          selectedIndex: safeIndex,
          surfaceTintColor: AppColors.white,
          indicatorShape: const StadiumBorder(),
          onDestinationSelected: (next) {
            final branch = branchForItem[next];
            navigationShell.goBranch(
              branch,
              initialLocation: branch == navigationShell.currentIndex,
            );
          },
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
      ),
    );
  }

  static Widget _selectedTabIcon(IconData icon) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: AppColors.white),
        Positioned(
          right: -2,
          bottom: -1,
          child: Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
