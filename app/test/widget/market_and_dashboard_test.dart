import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/market_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/candlestick_chart.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/dashboard_market_card.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/holding_strip.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

import '../support/share_trade_test_support.dart';

ShareMarketSummary _summary({bool marketOpen = true}) {
  return ShareMarketSummary(
    price: '150.00',
    priceBasis: 'computed',
    change24hPercent: 2.5,
    change7dPercent: 5,
    change30dPercent: 12,
    high24h: '155.00',
    low24h: '145.00',
    volume24h: 12,
    allTimeHigh: '160.00',
    allTimeLow: '100.00',
    marketOpen: marketOpen,
    offerPrice: '100.00',
    lastPriceUpdate: DateTime.utc(2026, 12, 27, 9),
    asOf: DateTime.utc(2026, 12, 27, 9),
  );
}

List<Override> _overrides(
  FakeShareTradeRepository repo, {
  MemberProfile? profile,
}) {
  return [
    shareTradeRepositoryProvider.overrideWithValue(repo),
    sharePriceEventsProvider.overrideWith((ref) => const Stream<int>.empty()),
    profileProvider.overrideWith((ref) async => profile ?? tradeTestProfile()),
    isOfflineProvider.overrideWithValue(false),
  ];
}

List<RouteBase> _routes() {
  return [
    GoRoute(path: '/market', builder: (context, state) => const MarketScreen()),
    GoRoute(
      path: '/market/request/:type',
      builder: (context, state) =>
          Scaffold(body: Text('request-${state.pathParameters['type']}')),
    ),
    GoRoute(
      path: '/market/requests',
      builder: (context, state) => const Scaffold(body: Text('my-requests')),
    ),
    GoRoute(
      path: '/market/requests/:id',
      builder: (context, state) =>
          Scaffold(body: Text('chat-${state.pathParameters['id']}')),
    ),
  ];
}

void main() {
  group('CandlestickChart', () {
    testWidgets('paints candles with zoom controls and average line', (
      tester,
    ) async {
      final candles = FakeShareTradeRepository().defaultCandles;
      await pumpTradeApp(
        tester,
        overrides: const [],
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 700,
              child: CandlestickChart(
                candles: candles,
                height: 360,
                averageBuyPrice: 125,
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('candlestick-chart')), findsOneWidget);
      expect(find.byKey(const Key('chart-zoom-in')), findsOneWidget);
      expect(find.byKey(const Key('chart-zoom-out')), findsOneWidget);
      expect(find.byKey(const Key('chart-reset')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chart-zoom-in')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('chart-zoom-out')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('chart-reset')));
      await tester.pump();

      final chart = find.byKey(const Key('candlestick-chart'));
      final center = tester.getCenter(chart);
      await tester.tapAt(center);
      await tester.pump();
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
    });

    testWidgets('compact chart hides zoom controls and gestures', (
      tester,
    ) async {
      final candles = FakeShareTradeRepository().defaultCandles;
      await pumpTradeApp(
        tester,
        overrides: const [],
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: CandlestickChart(
              candles: candles,
              height: 80,
              compact: true,
              interval: '4h',
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('candlestick-chart')), findsOneWidget);
      expect(find.byKey(const Key('chart-zoom-in')), findsNothing);
    });

    testWidgets('empty candles renders a no-data state', (tester) async {
      await pumpTradeApp(
        tester,
        overrides: const [],
        home: const Scaffold(
          body: SizedBox(
            width: 320,
            child: CandlestickChart(candles: [], height: 160),
          ),
        ),
      );
      expect(find.text('No market data yet'), findsOneWidget);
      expect(find.byKey(const Key('candlestick-chart')), findsNothing);
    });
  });

  group('HoldingStrip', () {
    testWidgets('shows shares, value and average buy price', (tester) async {
      await pumpTradeApp(
        tester,
        overrides: const [],
        home: const Scaffold(
          body: HoldingStrip(
            holding: ShareHoldingSummary(
              shares: 12,
              currentValue: '1800.00',
              averageBuyPrice: '125.00',
              livePrice: '150.00',
            ),
          ),
        ),
      );
      expect(find.text('Your holding'), findsOneWidget);
      expect(find.text('Shares'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('ETB 1800.00'), findsOneWidget);
      expect(find.text('Avg buy price'), findsOneWidget);
      expect(find.text('ETB 125.00'), findsOneWidget);
    });

    testWidgets('shows a dash when average buy price is unavailable', (
      tester,
    ) async {
      await pumpTradeApp(
        tester,
        overrides: const [],
        home: const Scaffold(
          body: HoldingStrip(
            holding: ShareHoldingSummary(
              shares: 0,
              currentValue: '0.00',
              livePrice: '150.00',
            ),
          ),
        ),
      );
      expect(find.text('—'), findsOneWidget);
    });
  });

  group('DashboardMarketCard', () {
    testWidgets('shows live price, change, preview and opens market', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      await pumpTradeRouter(
        tester,
        initialLocation: '/home',
        overrides: _overrides(repo),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const Scaffold(
              body: SingleChildScrollView(child: DashboardMarketCard()),
            ),
          ),
          GoRoute(
            path: '/market',
            builder: (context, state) =>
                const Scaffold(body: Text('market-page')),
          ),
        ],
      );

      expect(find.byKey(const Key('dashboard-market-card')), findsOneWidget);
      expect(find.text('Share market'), findsOneWidget);
      expect(find.text('ETB 150.00'), findsOneWidget);
      expect(find.text('+2.50%'), findsOneWidget);
      expect(find.text('Market open'), findsOneWidget);
      expect(find.byKey(const Key('dashboard-market-preview')), findsOneWidget);
      expect(find.text('Open market'), findsOneWidget);

      await tester.tap(find.byKey(const Key('dashboard-market-card')));
      await tester.pumpAndSettle();
      expect(find.text('market-page'), findsOneWidget);
    });

    testWidgets('shows closed badge when the market is closed', (tester) async {
      final repo = FakeShareTradeRepository()
        ..summary = _summary(marketOpen: false);
      await pumpTradeApp(
        tester,
        overrides: _overrides(repo),
        home: const Scaffold(
          body: SingleChildScrollView(child: DashboardMarketCard()),
        ),
      );
      expect(find.text('Trading is closed'), findsOneWidget);
      expect(find.text('Market open'), findsNothing);
    });
  });

  group('MarketScreen', () {
    testWidgets('chart tab shows live price, stats, intervals and holding', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(repo),
        routes: _routes(),
      );

      expect(find.byKey(const Key('market-price-header')), findsOneWidget);
      expect(find.byKey(const Key('market-live-price')), findsOneWidget);
      expect(find.text('ETB 150.00'), findsWidgets);
      expect(find.text('+2.50%'), findsOneWidget);
      expect(find.text('24h high'), findsOneWidget);
      expect(find.text('ETB 155.00'), findsOneWidget);
      expect(find.text('24h low'), findsOneWidget);
      expect(find.text('ETB 145.00'), findsOneWidget);
      expect(find.text('24h volume'), findsOneWidget);
      expect(find.text('12'), findsWidgets);
      expect(find.text('Computed from NAV'), findsOneWidget);
      expect(find.byKey(const Key('market-candlestick-chart')), findsOneWidget);
      expect(find.text('Your holding'), findsOneWidget);
      expect(find.text('ETB 1800.00'), findsOneWidget);
      for (final interval in ['15m', '1h', '4h', '1D', '1W']) {
        expect(find.byKey(Key('market-interval-$interval')), findsOneWidget);
      }
      expect(repo.lastCandlesInterval, '1D');

      await tester.tap(find.byKey(const Key('market-interval-1h')));
      await tester.pumpAndSettle();
      expect(repo.lastCandlesInterval, '1h');
      expect(find.byKey(const Key('market-candlestick-chart')), findsOneWidget);
    });

    testWidgets('about tab is populated from getAbout with tooltips', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(repo),
        routes: _routes(),
      );

      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('about-header')), findsOneWidget);
      expect(find.byKey(const Key('about-live-price')), findsOneWidget);
      expect(find.text('About Maida SACCO share'), findsWidgets);
      expect(find.text('Authorised shares'), findsOneWidget);
      expect(find.text('Offered shares'), findsOneWidget);
      expect(find.text('1000'), findsNWidgets(2));
      expect(find.text('Shares sold'), findsOneWidget);
      expect(find.text('Circulating shares'), findsOneWidget);
      expect(find.text('240'), findsNWidgets(2));
      expect(find.text('Available shares'), findsOneWidget);
      expect(find.text('760'), findsOneWidget);
      expect(find.text('Pooled cash'), findsOneWidget);
      expect(find.text('ETB 36000.00'), findsNWidgets(2));
      expect(find.text('Net other assets'), findsOneWidget);
      expect(find.text('Total NAV'), findsOneWidget);
      expect(
        find.text('Figures come live from the SACCO share ledger.'),
        findsWidgets,
      );
      expect(
        find.text(
          'Each share is worth pooled cash plus net other assets, '
          'divided by shares sold.',
        ),
        findsOneWidget,
      );
      expect(find.byType(InfoIcon), findsWidgets);

      final tooltip = find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip &&
            widget.message ==
                'The maximum number of shares the SACCO is authorised to issue.',
      );
      expect(tooltip, findsOneWidget);
      await tester.tap(tooltip);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text(
          'The maximum number of shares the SACCO is authorised to issue.',
        ),
        findsWidgets,
      );
    });

    testWidgets('trade tab starts buy and sell requests for verified members', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(repo),
        routes: _routes(),
      );

      await tester.tap(find.text('Trade'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trade-buy-button')), findsOneWidget);
      expect(find.byKey(const Key('trade-sell-button')), findsOneWidget);
      expect(find.text('Available to buy'), findsOneWidget);
      expect(find.text('760'), findsOneWidget);
      expect(find.text('Shares you hold'), findsOneWidget);
      expect(find.text('12'), findsWidgets);
      expect(find.text('You have no share requests yet.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trade-buy-button')));
      await tester.pumpAndSettle();
      expect(find.text('request-buy'), findsOneWidget);
    });

    testWidgets('unverified member is blocked from creating a request', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository();
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(
          repo,
          profile: tradeTestProfile(status: MemberStatus.pendingReview),
        ),
        routes: _routes(),
      );

      await tester.tap(find.text('Trade'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trade-buy-button')));
      await tester.pump();

      expect(
        find.text(
          'Your account must be verified before performing this action.',
        ),
        findsOneWidget,
      );
      expect(find.text('request-buy'), findsNothing);
    });

    testWidgets('market closed shows banners and blocks buy', (tester) async {
      final repo = FakeShareTradeRepository()
        ..summary = _summary(marketOpen: false)
        ..marketClosed = true;
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(repo),
        routes: _routes(),
      );

      expect(
        find.text(
          'Share trading is temporarily closed. You can still view the market '
          'and manage open requests.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Trade'));
      await tester.pumpAndSettle();
      expect(find.text('Trading is closed'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trade-buy-button')));
      await tester.pump();
      expect(find.text('Share trading is currently closed.'), findsOneWidget);
      expect(find.text('request-buy'), findsNothing);
    });

    testWidgets('empty candle data and summary error show states', (
      tester,
    ) async {
      final repo = FakeShareTradeRepository()
        ..candlesByInterval['1D'] = const [];
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(repo),
        routes: _routes(),
      );
      expect(find.text('No market data yet'), findsOneWidget);
      expect(
        find.text('Candles will appear after the first share price update.'),
        findsOneWidget,
      );
      expect(find.text('Refresh'), findsOneWidget);
    });

    testWidgets('summary error renders retry panel', (tester) async {
      final repo = FakeShareTradeRepository()
        ..summaryError = Exception('service unavailable');
      await pumpTradeRouter(
        tester,
        initialLocation: '/market',
        overrides: _overrides(repo),
        routes: _routes(),
      );
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
