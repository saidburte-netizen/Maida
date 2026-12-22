import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maida_sacco/core/cache/cache_manager.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_state/data/cached_share_state_repository.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/share_state/domain/share_state_repository.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';

class _CountingShareStateRepository implements ShareStateRepository {
  int calls = 0;

  String get price => '${100 + (calls - 1) * 20}.00';

  @override
  Future<SharePricing> getSharePricing() async {
    calls++;
    return SharePricing(
      pooledCash: '1000.00',
      netOtherAssets: '0.00',
      soldShares: 10,
      authorizedShares: 1000,
      availableShares: 990,
      offerPrice: price,
      computedPrice: price,
      priceBasis: 'computed',
      asOf: DateTime.utc(2026, 1, 1),
      priceUpdateHours: 0,
      liveMode: true,
    );
  }

  @override
  Future<ShareState> getShareState() =>
      throw UnimplementedError('not used by this test');

  @override
  Future<List<ShareState>> getShareHistory({
    required int limit,
    int? beforeVersion,
  }) => throw UnimplementedError('not used by this test');

  @override
  Stream<ShareState> watchShareState() =>
      throw UnimplementedError('not used by this test');

  @override
  Future<List<SharePricePoint>> listSharePriceHistory({required int limit}) =>
      throw UnimplementedError('not used by this test');

  @override
  Future<ShareReport> getShareReport({int days = 30}) =>
      throw UnimplementedError('not used by this test');
}

class _PricingProbe extends ConsumerWidget {
  const _PricingProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pricing = ref.watch(sharePricingProvider);
    return Scaffold(
      body: Center(
        child: Text(
          pricing.when(
            data: (p) => Money.formatEtb(p.computedPrice),
            loading: () => 'loading',
            error: (e, _) => 'error',
          ),
        ),
      ),
    );
  }
}

void main() {
  testWidgets('each price event refetches pricing and updates the UI', (
    tester,
  ) async {
    final events = StreamController<int>.broadcast(sync: true);
    addTearDown(events.close);
    final repository = _CountingShareStateRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharePriceEventsProvider.overrideWith((ref) => events.stream),
          shareStateRepositoryProvider.overrideWithValue(
            CachedShareStateRepository(repository, CacheManager()),
          ),
        ],
        child: const MaterialApp(home: _PricingProbe()),
      ),
    );
    await tester.pumpAndSettle();

    // The first build performs one fetch; each distinct event must cause one
    // more fetch (AsyncData(1) -> AsyncData(2) are not equal).
    final initialCalls = repository.calls;
    expect(initialCalls, 1);
    expect(find.text('ETB 100.00'), findsOneWidget);

    events.add(1);
    await tester.pumpAndSettle();
    expect(repository.calls, initialCalls + 1);
    expect(find.text('ETB 120.00'), findsOneWidget);

    events.add(2);
    await tester.pumpAndSettle();
    expect(repository.calls, initialCalls + 2);
    expect(find.text('ETB 140.00'), findsOneWidget);
  });

  test('sharePriceEventsProvider emits increasing counters', () async {
    final events = StreamController<int>.broadcast(sync: true);
    addTearDown(events.close);
    final container = ProviderContainer(
      overrides: [
        sharePriceEventsProvider.overrideWith((ref) => events.stream),
      ],
    );
    addTearDown(container.dispose);

    final seen = <int>[];
    final subscription = container.listen(sharePriceEventsProvider, (_, value) {
      final counter = value.valueOrNull;
      if (counter != null) seen.add(counter);
    });
    addTearDown(subscription.close);

    events
      ..add(1)
      ..add(2);
    await pumpEventQueue();
    expect(seen, [1, 2]);
  });
}
