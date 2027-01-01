import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/auth/presentation/login_screen.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:maida_sacco/features/notifications/presentation/notification_providers.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_screen.dart';
import 'package:maida_sacco/features/onboarding/presentation/splash_screen.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_request.dart';
import 'package:maida_sacco/features/settings/presentation/account_deletion_providers.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/presentation/home_screen.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';
import 'package:maida_sacco/features/staff/presentation/staff_screen.dart';

void main() {
  final shareState = ShareState(
    version: 1,
    asOf: DateTime.utc(2026, 1, 1),
    currency: 'ETB',
    authorizedShares: 1000,
    soldShares: 240,
    remainingShares: 760,
    offerPrice: '100.00',
    soldValue: '24000.00',
    remainingValue: '76000.00',
    pooledCash: '24000.00',
    currentShareValue: '100.00',
    policyCode: 'nav_v1',
    policyVersion: 1,
  );
  final pricing = SharePricing(
    pooledCash: '24000.00',
    netOtherAssets: '0.00',
    soldShares: 240,
    authorizedShares: 1000,
    availableShares: 760,
    offerPrice: '100.00',
    computedPrice: '100.00',
    priceBasis: 'offer',
    asOf: DateTime.utc(2026, 1, 1),
  );
  List<Override> priceOverrides() => [
    sharePricingProvider.overrideWith((ref) async => pricing),
    sharePriceHistoryProvider.overrideWith(
      (ref, limit) async => const <SharePricePoint>[],
    ),
    priceChangeProvider.overrideWith((ref) async => null),
  ];

  final memberProfile = MemberProfile(
    id: 'member-id',
    memberNo: 'MD-000001',
    fullName: 'Test Member',
    status: MemberStatus.verified,
    roles: const {StaffRole.member},
  );
  final secretaryProfile = MemberProfile(
    id: 'staff-id',
    memberNo: 'MD-000002',
    fullName: 'Test Secretary',
    status: MemberStatus.verified,
    roles: const {StaffRole.member, StaffRole.secretary},
  );

  Future<void> pumpGolden(
    WidgetTester tester, {
    required Widget screen,
    required List<Override> overrides,
    required String golden,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final previousComparator = goldenFileComparator;
    goldenFileComparator = _TolerantGoldenFileComparator(
      Uri.parse('test/goldens/screen_goldens_test.dart'),
    );
    addTearDown(() => goldenFileComparator = previousComparator);

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: supportedAppLocales,
          home: screen,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    await expectLater(find.byType(Scaffold).first, matchesGoldenFile(golden));
  }

  testWidgets('login screen golden', (tester) async {
    await pumpGolden(
      tester,
      screen: const LoginScreen(),
      overrides: const [],
      golden: 'goldens/login.png',
    );
  });

  testWidgets('splash screen golden', (tester) async {
    await pumpGolden(
      tester,
      screen: const SplashScreen(),
      overrides: const [],
      golden: 'goldens/splash.png',
      settle: false,
    );
  });

  testWidgets('dashboard screen golden', (tester) async {
    await pumpGolden(
      tester,
      screen: const HomeScreen(),
      overrides: [
        profileProvider.overrideWith((ref) async => memberProfile),
        shareStateControllerProvider.overrideWith(
          () => _FixedShareStateController(
            ShareStateViewData(
              state: shareState,
              isStale: false,
              fetchedAt: DateTime.utc(2026, 1, 1),
            ),
          ),
        ),
        isOfflineProvider.overrideWith((ref) => false),
        holdingsProvider.overrideWith(
          (ref) async => const MemberHolding(shares: 12),
        ),
        shareHistoryProvider.overrideWith((ref) async => const <ShareState>[]),
        sharePriceEventsProvider.overrideWith(
          (ref) => const Stream<int>.empty(),
        ),
        shareTradeRepositoryProvider.overrideWithValue(
          FakeShareTradeRepository(),
        ),
        unreadNotificationCountProvider.overrideWith((ref) async => 0),
        ...priceOverrides(),
      ],
      golden: 'goldens/dashboard.png',
    );
  });

  testWidgets('my shares screen golden', (tester) async {
    await pumpGolden(
      tester,
      screen: const MySharesScreen(),
      overrides: [
        holdingsProvider.overrideWith(
          (ref) async => const MemberHolding(shares: 12),
        ),
        myRequestsProvider.overrideWith(
          (ref) async => const <SharePurchaseRequest>[],
        ),
        myTransactionsProvider.overrideWith(
          (ref, limit) async => const <MemberTransaction>[],
        ),
        ...priceOverrides(),
      ],
      golden: 'goldens/my_shares.png',
    );
  });

  testWidgets('staff dashboard screen golden', (tester) async {
    await pumpGolden(
      tester,
      screen: const StaffScreen(),
      overrides: [
        profileProvider.overrideWith((ref) async => secretaryProfile),
        shareStateControllerProvider.overrideWith(
          () => _FixedShareStateController(
            ShareStateViewData(
              state: shareState,
              isStale: false,
              fetchedAt: DateTime.utc(2026, 1, 1),
            ),
          ),
        ),
        balanceCheckProvider.overrideWith(
          (ref) async => const <BalanceCheckFailure>[],
        ),
        memberQueueProvider.overrideWith(
          (ref) async => const <MemberQueueItem>[],
        ),
        kycReviewQueueProvider.overrideWith(
          (ref) async => const <KycReviewItem>[],
        ),
        staffAccountDeletionRequestsProvider.overrideWith(
          (ref) async => const <AccountDeletionRequest>[],
        ),
        sharePriceEventsProvider.overrideWith(
          (ref) => const Stream<int>.empty(),
        ),
        shareTradeRepositoryProvider.overrideWithValue(
          FakeShareTradeRepository(),
        ),
      ],
      golden: 'goldens/staff_dashboard.png',
    );
  });
}

class _FixedShareStateController extends ShareStateController {
  _FixedShareStateController(this._value);

  final ShareStateViewData _value;

  @override
  Future<ShareStateViewData> build() async => _value;
}

class _TolerantGoldenFileComparator extends LocalFileComparator {
  _TolerantGoldenFileComparator(super.testFile);

  /// Allows rounding differences of a few subpixels across rendering hosts.
  static const double _tolerance = 0.0001;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final ComparisonResult result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );

    final bool passed = result.passed || result.diffPercent <= _tolerance;
    if (passed) {
      result.dispose();
      return true;
    }

    final String error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
