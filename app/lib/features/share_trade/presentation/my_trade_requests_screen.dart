import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

class MyTradeRequestsScreen extends ConsumerStatefulWidget {
  const MyTradeRequestsScreen({super.key});

  @override
  ConsumerState<MyTradeRequestsScreen> createState() =>
      _MyTradeRequestsScreenState();
}

class _MyTradeRequestsScreenState extends ConsumerState<MyTradeRequestsScreen> {
  String _filter = 'all';

  Future<void> _refresh() async {
    ref.invalidate(myTradeRequestsProvider);
    try {
      await ref.read(myTradeRequestsProvider.future);
    } catch (_) {
      // The error state is rendered below.
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(myTradeRequestsProvider);
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.tradeMyRequests),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: requestsAsync.when(
            data: (list) {
              final filtered = _filter == 'all'
                  ? list.items
                  : list.items
                        .where(
                          (request) =>
                              tradeStatusValue(request.status) == _filter,
                        )
                        .toList();
              final counts = list.counts;
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('my-requests-new-buy'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () =>
                                context.push('/market/request/buy'),
                            icon: const Icon(Icons.add_shopping_cart, size: 18),
                            label: Text(context.l10n.tradeBuyShares),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('my-requests-new-sell'),
                            onPressed: () =>
                                context.push('/market/request/sell'),
                            icon: const Icon(Icons.sell_outlined, size: 18),
                            label: Text(context.l10n.tradeSellShares),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip(
                            'all',
                            context.l10n.staffTradeFilterAll,
                            list.total,
                          ),
                          _filterChip(
                            'open',
                            context.l10n.tradeOpenRequests,
                            _count(counts, 'open'),
                          ),
                          _filterChip(
                            'in_review',
                            context.l10n.tradeInReviewRequests,
                            _count(counts, 'in_review'),
                          ),
                          _filterChip(
                            'completed',
                            context.l10n.tradeCompletedRequests,
                            _count(counts, 'completed'),
                          ),
                          _filterChip(
                            'rejected',
                            context.l10n.tradeRejectedRequests,
                            _count(counts, 'rejected'),
                          ),
                          _filterChip(
                            'cancelled',
                            context.l10n.tradeCancelledRequests,
                            _count(counts, 'cancelled'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 36,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 40,
                                color: AppColors.slate.withValues(alpha: 0.6),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                context.l10n.tradeNoRequests,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      for (final request in filtered) ...[
                        TradeRequestCard(
                          request: request,
                          showAmount: true,
                          onTap: () =>
                              context.push('/market/requests/${request.id}'),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              );
            },
            loading: () => ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                ShimmerBox(height: 48),
                SizedBox(height: 12),
                ShimmerBox(height: 110),
                SizedBox(height: 10),
                ShimmerBox(height: 110),
              ],
            ),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(myTradeRequestsProvider),
            ),
          ),
        ),
      ),
    );
  }

  int _count(Map<String, int> counts, String key) => counts[key] ?? 0;

  Widget _filterChip(String value, String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: Key('my-requests-filter-$value'),
        label: Text('$label ($count)'),
        selected: _filter == value,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}
