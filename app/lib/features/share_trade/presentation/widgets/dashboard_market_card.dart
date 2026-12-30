import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/candlestick_chart.dart';

/// Dashboard live-price card with 24h change and a compact 7-day candle
/// preview. Tapping anywhere opens the full market screen.
class DashboardMarketCard extends ConsumerWidget {
  const DashboardMarketCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(shareMarketSummaryProvider);
    final summary = summaryAsync.valueOrNull;
    if (summary == null) {
      // Keep the dashboard usable when the market provider is unavailable
      // (for example in older cached sessions); the full market screen shows
      // detailed loading and error states.
      return summaryAsync.hasError
          ? const SizedBox.shrink()
          : const SizedBox.shrink();
    }
    final preview = ref.watch(sharePreviewCandlesProvider);
    final up = summary.change24hPercent >= 0;
    final changeColor = up ? const Color(0xFF7CE0B0) : const Color(0xFFFF8A80);
    final changeText =
        '${up ? '+' : ''}${summary.change24hPercent.toStringAsFixed(2)}%';

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        key: const Key('dashboard-market-card'),
        onTap: () => context.push('/market'),
        child: Ink(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.candlestick_chart,
                      color: AppColors.gold,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.shareMarket,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: summary.marketOpen
                            ? AppColors.success.withValues(alpha: 0.28)
                            : AppColors.alert.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        summary.marketOpen
                            ? context.l10n.marketOpen
                            : context.l10n.marketClosedTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        Money.formatEtb(summary.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: changeColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          changeText,
                          style: TextStyle(
                            color: changeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${context.l10n.marketChange7d}: '
                  '${summary.change7dPercent.toStringAsFixed(2)}%   ·   '
                  '${context.l10n.marketChange30d}: '
                  '${summary.change30dPercent.toStringAsFixed(2)}%',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
                const SizedBox(height: 10),
                preview.when(
                  data: (candles) {
                    if (candles.candles.isEmpty) {
                      return SizedBox(
                        height: 64,
                        child: Center(
                          child: Text(
                            context.l10n.marketNoData,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      );
                    }
                    return IgnorePointer(
                      child: CandlestickChart(
                        key: const Key('dashboard-market-preview'),
                        candles: candles.candles,
                        height: 68,
                        compact: true,
                        interval: '4h',
                      ),
                    );
                  },
                  loading: () => Container(
                    height: 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFF031E4F),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  error: (error, _) => Container(
                    height: 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFF031E4F),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        context.l10n.marketNoData,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      context.l10n.shareMarketPreview,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      context.l10n.shareMarketOpenCta,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
