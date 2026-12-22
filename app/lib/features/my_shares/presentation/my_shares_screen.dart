import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/live_price_badge.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_change_indicator.dart';
import 'my_shares_providers.dart';

class MySharesScreen extends ConsumerStatefulWidget {
  const MySharesScreen({super.key});

  @override
  ConsumerState<MySharesScreen> createState() => _MySharesScreenState();
}

class _MySharesScreenState extends ConsumerState<MySharesScreen> {
  int _transactionLimit = 20;

  @override
  Widget build(BuildContext context) {
    final holdings = ref.watch(holdingsProvider);
    final requests = ref.watch(myRequestsProvider);
    final transactions = ref.watch(myTransactionsProvider(_transactionLimit));
    final pricing = ref.watch(sharePricingProvider).valueOrNull;
    final change = ref.watch(priceChangeProvider).valueOrNull;
    void refreshPrice() {
      ref
        ..invalidate(sharePricingProvider)
        ..invalidate(sharePriceHistoryProvider)
        ..invalidate(priceChangeProvider)
        ..invalidate(shareReportProvider);
    }

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.myShares),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(holdingsProvider);
              ref.invalidate(myRequestsProvider);
              ref.invalidate(myTransactionsProvider);
              refreshPrice();
            },
            tooltip: context.l10n.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(holdingsProvider);
              ref.invalidate(myRequestsProvider);
              ref.invalidate(myTransactionsProvider);
              refreshPrice();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.price_change,
                          color: AppColors.gold,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Share price'),
                              const SizedBox(height: 4),
                              Text(
                                Money.formatEtb(
                                  pricing?.computedPrice ?? '0.00',
                                ),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: AppColors.navy,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              if (change != null) ...[
                                const SizedBox(height: 4),
                                PriceChangeIndicator(change: change),
                              ],
                            ],
                          ),
                        ),
                        LivePriceBadge(live: pricing?.liveMode ?? false),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                holdings.when(
                  data: (value) => Card(
                    clipBehavior: Clip.antiAlias,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: AppColors.headerGradient,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.sharesHeld,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: AppColors.white),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${value.shares}',
                              style: Theme.of(context).textTheme.headlineLarge
                                  ?.copyWith(color: AppColors.white),
                            ),
                            if (pricing?.liveMode ?? false) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Value at live price: '
                                '${Money.formatDecimalEtb(Money.multiply(Money.parse(pricing!.computedPrice), value.shares))}',
                                style: const TextStyle(color: AppColors.white),
                              ),
                            ],
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.navyDeep,
                              ),
                              onPressed: () => context.go('/my-shares/request'),
                              icon: const Icon(Icons.add_shopping_cart),
                              label: Text(context.l10n.requestBuyShares),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  loading: () => const ShimmerBox(height: 160),
                  error: (error, _) => AppErrorView(error: error),
                ),
                const SizedBox(height: 24),
                Text(
                  context.l10n.myRequests,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                requests.when(
                  data: (items) => items.isEmpty
                      ? Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(child: Text(context.l10n.noRequests)),
                          ),
                        )
                      : Column(
                          children: [
                            for (final request in items)
                              Card(
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.receipt_long_outlined,
                                  ),
                                  title: Text(
                                    context.l10n.shareCount(request.shares),
                                  ),
                                  subtitle: request.createdAt == null
                                      ? null
                                      : Text(
                                          AddisTime.format(request.createdAt!),
                                        ),
                                  trailing: _StatusChip(status: request.status),
                                ),
                              ),
                          ],
                        ),
                  loading: () => const ShimmerBox(height: 88),
                  error: (error, _) => AppErrorView(error: error),
                ),
                const SizedBox(height: 24),
                Text(
                  context.l10n.transactions,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                transactions.when(
                  data: (items) => Column(
                    children: [
                      if (items.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Text(context.l10n.noTransactions),
                            ),
                          ),
                        ),
                      for (final item in items)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.swap_horiz),
                            title: Text(_transactionLabel(context, item.kind)),
                            subtitle: Text(
                              [
                                if (item.createdAt != null)
                                  AddisTime.format(item.createdAt!),
                                if (item.memo != null && item.memo!.isNotEmpty)
                                  item.memo!,
                              ].join(' · '),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (item.shares != null)
                                  Text(context.l10n.shareCount(item.shares!)),
                                if (item.amount != null)
                                  Text(Money.formatEtb(item.amount!)),
                              ],
                            ),
                          ),
                        ),
                      if (items.length >= _transactionLimit)
                        TextButton(
                          onPressed: () =>
                              setState(() => _transactionLimit += 20),
                          child: Text(context.l10n.loadMore),
                        ),
                    ],
                  ),
                  loading: () => const ShimmerBox(height: 132),
                  error: (error, _) => AppErrorView(error: error),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _transactionLabel(BuildContext context, String kind) {
    return switch (kind) {
      'share_purchase' => context.l10n.categorySharePurchase,
      'share_redemption' => context.l10n.categoryShareRedemption,
      'deposit' => context.l10n.categoryDeposit,
      'withdrawal' => context.l10n.categoryWithdrawal,
      'expense' => context.l10n.categoryExpense,
      'income' => context.l10n.categoryIncome,
      'adjustment' => context.l10n.categoryAdjustment,
      _ => kind,
    };
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final PurchaseRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      PurchaseRequestStatus.pending => (
        context.l10n.requestStatusPending,
        AppColors.darkGold,
      ),
      PurchaseRequestStatus.confirmed => (
        context.l10n.requestStatusConfirmed,
        AppColors.success,
      ),
      PurchaseRequestStatus.rejected => (
        context.l10n.requestStatusRejected,
        AppColors.alert,
      ),
      PurchaseRequestStatus.cancelled => (
        context.l10n.requestStatusCancelled,
        AppColors.slate,
      ),
      PurchaseRequestStatus.expired => (
        context.l10n.requestStatusExpired,
        AppColors.slate,
      ),
      PurchaseRequestStatus.unknown => (
        context.l10n.statusUnknown,
        AppColors.slate,
      ),
    };
    return Chip(
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide.none,
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
