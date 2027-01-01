import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/l10n/generated/app_localizations.dart';
import 'package:maida_sacco/core/l10n/supported_locales.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_theme.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_screen.dart';
import 'package:maida_sacco/features/my_shares/presentation/request_purchase_screen.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';

SharePricing _pricing({required bool liveMode}) => SharePricing(
  pooledCash: '0.00',
  netOtherAssets: '0.00',
  soldShares: 0,
  authorizedShares: 1000,
  availableShares: 1000,
  offerPrice: '100.00',
  computedPrice: '100.00',
  priceBasis: 'offer',
  asOf: DateTime.utc(2026, 12, 19),
  liveMode: liveMode,
);

ShareStateViewData _viewData() => ShareStateViewData(
  state: ShareState(
    version: 1,
    asOf: DateTime.utc(2026, 12, 19),
    currency: 'ETB',
    authorizedShares: 1000,
    soldShares: 0,
    remainingShares: 1000,
    offerPrice: '100.00',
    soldValue: '0.00',
    remainingValue: '100000.00',
    pooledCash: '0.00',
    currentShareValue: '100.00',
    policyCode: 'nav_v1',
    policyVersion: 1,
  ),
  isStale: false,
  fetchedAt: DateTime.utc(2026, 12, 19),
);

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  List<Override> extra,
) async {
  tester.view.physicalSize = const Size(900, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        shareStateControllerProvider.overrideWith(
          () => _FixedShareStateController(_viewData()),
        ),
        sharePricingProvider.overrideWith(
          (ref) async => _pricing(liveMode: true),
        ),
        sharePriceHistoryProvider.overrideWith(
          (ref, limit) async => const <SharePricePoint>[],
        ),
        priceChangeProvider.overrideWith((ref) async => null),
        isOfflineProvider.overrideWith((ref) => false),
        ...extra,
      ],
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
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('buy shares shows the live price and final amount note', (
    tester,
  ) async {
    await _pump(tester, const RequestPurchaseScreen(), const []);

    expect(find.text('Live price per share'), findsOneWidget);
    expect(find.text('Amount at live price'), findsOneWidget);
    expect(
      find.textContaining('The final amount is set when an admin confirms'),
      findsOneWidget,
    );
  });

  testWidgets('my shares values holdings at the live price', (tester) async {
    await _pump(tester, const MySharesScreen(), [
      holdingsProvider.overrideWith(
        (ref) async => const MemberHolding(shares: 12),
      ),
      myRequestsProvider.overrideWith(
        (ref) async => const <SharePurchaseRequest>[],
      ),
      myTransactionsProvider.overrideWith(
        (ref, limit) async => const <MemberTransaction>[],
      ),
    ]);

    expect(find.text('Value at live price: ETB 1200.00'), findsOneWidget);
  });
}

class _FixedShareStateController extends ShareStateController {
  _FixedShareStateController(this._value);

  final ShareStateViewData _value;

  @override
  Future<ShareStateViewData> build() async => _value;
}
