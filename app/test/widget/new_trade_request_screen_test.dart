import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/data/fake_share_trade_repository.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/new_trade_request_screen.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';

import '../support/share_trade_test_support.dart';

List<Override> _overrides(
  FakeShareTradeRepository repo, {
  MemberProfile? profile,
  bool offline = false,
}) {
  return [
    shareTradeRepositoryProvider.overrideWithValue(repo),
    sharePriceEventsProvider.overrideWith((ref) => const Stream<int>.empty()),
    profileProvider.overrideWith((ref) async => profile ?? tradeTestProfile()),
    isOfflineProvider.overrideWithValue(offline),
  ];
}

Future<void> _pumpNewRequest(
  WidgetTester tester,
  FakeShareTradeRepository repo, {
  String type = 'buy',
  MemberProfile? profile,
  bool offline = false,
}) async {
  await pumpTradeRouter(
    tester,
    initialLocation: '/market/request/$type',
    overrides: _overrides(repo, profile: profile, offline: offline),
    routes: [
      GoRoute(
        path: '/market/request/:type',
        builder: (context, state) => NewTradeRequestScreen(
          type: tradeTypeFromString(state.pathParameters['type']),
        ),
      ),
      GoRoute(
        path: '/market/requests/:id',
        builder: (context, state) =>
            Scaffold(body: Text('chat-${state.pathParameters['id']}')),
      ),
    ],
  );
}

void main() {
  testWidgets('buy request shows live price and updates estimated total', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository();
    await _pumpNewRequest(tester, repo);

    expect(find.text('New buy request'), findsOneWidget);
    expect(find.byKey(const Key('new-trade-live-price')), findsOneWidget);
    expect(find.text('ETB 150.00'), findsNWidgets(2));
    expect(
      find.text(
        'The final price is set at approval using the live share price.',
      ),
      findsWidgets,
    );
    var total = tester.widget<Text>(
      find.byKey(const Key('new-trade-estimated-total')),
    );
    expect(total.data, 'ETB 150.00');

    await tester.tap(find.byKey(const Key('new-trade-plus')));
    await tester.pump();
    total = tester.widget<Text>(
      find.byKey(const Key('new-trade-estimated-total')),
    );
    expect(total.data, 'ETB 300.00');
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('new-trade-quantity')))
          .controller
          ?.text,
      '2',
    );

    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(repo.lastCreateType, 'buy');
    expect(repo.lastCreateShares, 2);
    expect(repo.lastCreateKey, isNotEmpty);
    expect(find.text('chat-req-1'), findsOneWidget);
  });

  testWidgets('sell request uses held shares as limit', (tester) async {
    final repo = FakeShareTradeRepository();
    await _pumpNewRequest(tester, repo, type: 'sell');

    expect(find.text('New sell request'), findsOneWidget);
    expect(find.text('Shares you hold: 12'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('new-trade-quantity')), '13');
    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pumpAndSettle();
    expect(find.text('You do not have enough shares.'), findsOneWidget);
    expect(repo.createCalls, 0);

    await tester.enterText(find.byKey(const Key('new-trade-quantity')), '12');
    await tester.pump();
    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pumpAndSettle();
    expect(repo.createCalls, 1);
    expect(repo.lastCreateType, 'sell');
    expect(repo.lastCreateShares, 12);
  });

  testWidgets('buy request validates quantity limits and zero', (tester) async {
    final repo = FakeShareTradeRepository();
    await _pumpNewRequest(tester, repo);

    await tester.enterText(find.byKey(const Key('new-trade-quantity')), '0');
    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pump();
    expect(find.text('Enter a positive whole number.'), findsOneWidget);
    expect(repo.createCalls, 0);

    await tester.enterText(find.byKey(const Key('new-trade-quantity')), '761');
    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pump();
    expect(
      find.text('Not enough shares are available for this request.'),
      findsOneWidget,
    );
    expect(repo.createCalls, 0);
  });

  testWidgets('failed submit keeps the same idempotency key for retry', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository()
      ..createError = const ValidationFailure('validation_failed', 'offline');
    await _pumpNewRequest(tester, repo);

    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not send request.'), findsOneWidget);
    final firstKey = repo.lastCreateKey;
    expect(firstKey, isNotEmpty);
    expect(repo.createCalls, 1);

    repo.createError = null;
    await tester.tap(find.byKey(const Key('new-trade-submit')));
    await tester.pumpAndSettle();
    expect(repo.createCalls, 2);
    expect(repo.lastCreateKey, firstKey);
    expect(find.text('chat-req-1'), findsOneWidget);
  });

  testWidgets('unverified member cannot submit and sees notice', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository();
    await _pumpNewRequest(
      tester,
      repo,
      profile: tradeTestProfile(status: MemberStatus.pendingReview),
    );

    expect(
      find.text('Your account must be verified before performing this action.'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('new-trade-submit')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('closed market shows switch notices and disables submit', (
    tester,
  ) async {
    final repo = FakeShareTradeRepository()
      ..summary = const ShareMarketSummary(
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
        marketOpen: false,
        offerPrice: '100.00',
      )
      ..marketClosed = true;
    await _pumpNewRequest(tester, repo);

    expect(find.byKey(const Key('new-trade-market-closed')), findsOneWidget);
    expect(find.text('Trading is closed'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('new-trade-submit')),
    );
    expect(button.onPressed, isNull);
    expect(repo.createCalls, 0);
  });

  testWidgets('offline member cannot submit', (tester) async {
    final repo = FakeShareTradeRepository();
    await _pumpNewRequest(tester, repo, offline: true);

    final button = tester.widget<FilledButton>(
      find.byKey(const Key('new-trade-submit')),
    );
    expect(button.onPressed, isNull);
  });
}
