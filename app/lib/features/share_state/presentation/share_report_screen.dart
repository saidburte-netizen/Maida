import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';
import 'package:maida_sacco/features/share_state/domain/share_report.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_history_chart.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/share_report_cash_shares_chart.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/candlestick_chart.dart';

class ShareReportScreen extends ConsumerStatefulWidget {
  const ShareReportScreen({super.key});

  @override
  ConsumerState<ShareReportScreen> createState() => _ShareReportScreenState();
}

class _ShareReportScreenState extends ConsumerState<ShareReportScreen> {
  int _days = 30;
  String _chartInterval = '1D';

  static const _chartIntervals = ['1h', '4h', '1D', '1W'];

  String _intervalLabel(BuildContext context, String value) {
    return switch (value) {
      '1h' => context.l10n.interval1h,
      '4h' => context.l10n.interval4h,
      '1W' => context.l10n.interval1w,
      _ => context.l10n.interval1d,
    };
  }

  List<SharePricePoint> _pricePoints(ShareReport report) {
    return report.series.reversed
        .map(
          (p) => SharePricePoint(
            price: p.price,
            basis: 'report',
            pooledCash: p.pooledCash,
            soldShares: p.soldShares,
            at: p.day,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(shareReportProvider(_days));
    final candles = ref.watch(
      shareCandlesProvider((interval: _chartInterval, from: null, to: null)),
    );
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: const Text('Share report'),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(shareReportProvider),
            tooltip: 'Refresh report',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SegmentedButton<int>(
                  key: const Key('share-report-days'),
                  segments: const [
                    ButtonSegment(value: 7, label: Text('7 days')),
                    ButtonSegment(value: 30, label: Text('30 days')),
                    ButtonSegment(value: 90, label: Text('90 days')),
                  ],
                  selected: {_days},
                  onSelectionChanged: (selection) =>
                      setState(() => _days = selection.first),
                ),
              ),
              Expanded(
                child: report.when(
                  data: (data) => RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(shareReportProvider(_days)),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                      children: [
                        _SummaryGrid(summary: data.summary),
                        const SizedBox(height: 16),
                        _ChartCard(
                          title: context.l10n.shareMarket,
                          trailing: Wrap(
                            spacing: 6,
                            children: [
                              for (final value in _chartIntervals)
                                ChoiceChip(
                                  key: Key('admin-candle-interval-$value'),
                                  label: Text(_intervalLabel(context, value)),
                                  selected: _chartInterval == value,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) =>
                                      setState(() => _chartInterval = value),
                                ),
                            ],
                          ),
                          child: candles.when(
                            data: (result) => result.candles.isEmpty
                                ? SizedBox(
                                    height: 220,
                                    child: Center(
                                      child: Text(
                                        context.l10n.marketNoData,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ),
                                  )
                                : CandlestickChart(
                                    key: const Key('admin-candlestick-chart'),
                                    candles: result.candles,
                                    height: 300,
                                    interval: _chartInterval,
                                  ),
                            loading: () => const ShimmerBox(height: 300),
                            error: (error, _) => SizedBox(
                              height: 220,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      context.l10n.loadFailed,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          ref.invalidate(shareCandlesProvider),
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: Text(context.l10n.tryAgain),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (!data.hasChartData)
                          const _EmptyReportState()
                        else ...[
                          _ChartCard(
                            title: 'Share price',
                            child: PriceHistoryChart(
                              points: _pricePoints(data),
                              height: 220,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _ChartCard(
                            title: 'Pooled cash & sold shares',
                            child: ShareReportCashSharesChart(
                              points: data.series,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  loading: () => ListView(
                    padding: const EdgeInsets.all(16),
                    children: const [
                      ShimmerBox(height: 140),
                      SizedBox(height: 16),
                      ShimmerBox(height: 220),
                    ],
                  ),
                  error: (error, _) => AppErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(shareReportProvider(_days)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final ShareReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final cards = <({String label, String value})>[
      (label: 'Share price', value: Money.formatEtb(summary.price)),
      (label: 'Sold shares', value: '${summary.soldShares}'),
      (label: 'Remaining shares', value: '${summary.remainingShares}'),
      (label: 'Pooled cash', value: Money.formatEtb(summary.pooledCash)),
      (label: 'Holders', value: '${summary.holders}'),
      (
        label: 'Total issued / redeemed',
        value: '${summary.totalIssued} / ${summary.totalRedeemed}',
      ),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.65,
      children: [
        for (final card in cards)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    card.label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    card.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyReportState extends StatelessWidget {
  const _EmptyReportState();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.show_chart,
              size: 48,
              color: AppColors.slate.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            Text(
              'No share report data yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Price, pooled cash and share snapshots will appear here after '
              'share or cash activity.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
