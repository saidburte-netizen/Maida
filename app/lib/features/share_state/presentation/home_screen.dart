import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/my_shares/domain/my_shares_models.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'share_state_controller.dart';
import 'share_state_providers.dart';
import 'widgets/share_value_hero_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(shareStateControllerProvider);
    final offline = ref.watch(isOfflineProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final verified = profile?.isVerified ?? false;
    final holdings = verified ? ref.watch(holdingsProvider) : null;
    final history = ref.watch(shareHistoryProvider);
    final pricing = ref.watch(sharePricingProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(context.l10n.appTitle),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(profileProvider),
            tooltip: context.l10n.refresh,
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const OfflineBanner(),
              Expanded(
                child: share.when(
                  data: (data) => RefreshIndicator(
                    onRefresh: () async {
                      await ref
                          .read(shareStateControllerProvider.notifier)
                          .refresh();
                      ref
                        ..invalidate(shareHistoryProvider)
                        ..invalidate(holdingsProvider)
                        ..invalidate(sharePricingProvider);
                    },
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ShareValueHeroCard(
                          state: data.state,
                          isStale: data.isStale,
                          isOffline: offline,
                          pricing: pricing,
                          onRefresh: () {
                            ref
                                .read(shareStateControllerProvider.notifier)
                                .refresh();
                            ref.invalidate(sharePricingProvider);
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                label: context.l10n.soldShares,
                                value: '${data.state.soldShares}',
                                icon: Icons.pie_chart_outline,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MetricCard(
                                label: context.l10n.remainingShares,
                                value: '${data.state.remainingShares}',
                                icon: Icons.inventory_2_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _MetricCard(
                          label: context.l10n.pooledCash,
                          value: Money.formatEtb(data.state.pooledCash),
                          icon: Icons.account_balance_wallet_outlined,
                        ),
                        const SizedBox(height: 12),
                        _MetricCard(
                          label: context.l10n.offerPrice,
                          value: Money.formatEtb(data.state.offerPrice),
                          icon: Icons.sell_outlined,
                        ),
                        if (verified) ...[
                          const SizedBox(height: 16),
                          _MySharesCard(holdings: holdings, share: data),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.shareHistory,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
                            child: SizedBox(
                              height: 220,
                              child: history.when(
                                data: (points) => points.isEmpty
                                    ? Center(child: Text(context.l10n.noData))
                                    : _HistoryChart(points: points),
                                loading: () => const ShimmerBox(height: 220),
                                error: (error, _) => Center(
                                  child: Text(context.l10n.loadFailed),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () => _showHelp(context),
                          icon: const Icon(Icons.info_outline),
                          label: Text(context.l10n.shareValueHelpTitle),
                        ),
                      ],
                    ),
                  ),
                  loading: () => ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const ShimmerBox(height: 176),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(child: ShimmerBox(height: 92)),
                          const SizedBox(width: 12),
                          const Expanded(child: ShimmerBox(height: 92)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const ShimmerBox(height: 96),
                      const SizedBox(height: 12),
                      const ShimmerBox(height: 96),
                    ],
                  ),
                  error: (error, _) => AppErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(shareStateControllerProvider),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _showHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.shareValueHelpTitle),
        content: Text(
          '${context.l10n.currentValueFormula}\n\n${context.l10n.remainingFormula}\n\n${context.l10n.shareValueHelp}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
  }
}

class _MySharesCard extends StatelessWidget {
  const _MySharesCard({required this.holdings, required this.share});

  final AsyncValue<MemberHolding>? holdings;
  final ShareStateViewData share;

  @override
  Widget build(BuildContext context) {
    final shares = holdings?.valueOrNull?.shares ?? 0;
    final value = Money.formatDecimalEtb(
      Money.multiply(Money.parse(share.state.currentShareValue), shares),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.savings, color: AppColors.gold, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.mySharesCard,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${context.l10n.sharesHeld}: $shares',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  context.l10n.currentValue,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.navy, size: 22),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryChart extends StatelessWidget {
  const _HistoryChart({required this.points});

  final List<ShareState> points;

  @override
  Widget build(BuildContext context) {
    final ordered = points.reversed.toList();
    final spots = <FlSpot>[
      for (var i = 0; i < ordered.length; i++)
        FlSpot(i.toDouble(), double.parse(ordered[i].currentShareValue)),
    ];
    final maxY = spots.isEmpty
        ? 1.0
        : spots.map((spot) => spot.y).reduce((a, b) => a > b ? a : b);
    final minY = spots.isEmpty
        ? 0.0
        : spots.map((spot) => spot.y).reduce((a, b) => a < b ? a : b);
    return LineChart(
      LineChartData(
        minY: (minY * 0.95).floorToDouble(),
        maxY: (maxY * 1.05).ceilToDouble(),
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 44),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: ordered.length <= 1
                  ? 1
                  : (ordered.length / 3).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= ordered.length)
                  return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    AddisTime.formatShort(ordered[index].asOf),
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: AppColors.slate),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.navy,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.navy.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}
