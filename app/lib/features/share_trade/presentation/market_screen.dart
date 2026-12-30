import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/candlestick_chart.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/holding_strip.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

const _panel = Color(0xFF0A2458);
const _panelBorder = Color(0x22FFFFFF);
const _muted = Color(0x99FFFFFF);

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  static const intervals = ['15m', '1h', '4h', '1D', '1W'];
  Timer? _timer;
  String _interval = '1D';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      ref
        ..invalidate(shareMarketSummaryProvider)
        ..invalidate(shareAboutProvider)
        ..invalidate(shareHoldingSummaryProvider)
        ..invalidate(shareCandlesProvider)
        ..invalidate(sharePreviewCandlesProvider)
        ..invalidate(myTradeRequestsProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(shareMarketSummaryProvider)
      ..invalidate(shareAboutProvider)
      ..invalidate(shareHoldingSummaryProvider)
      ..invalidate(shareCandlesProvider)
      ..invalidate(sharePreviewCandlesProvider)
      ..invalidate(myTradeRequestsProvider);
    try {
      await ref.read(shareMarketSummaryProvider.future);
    } catch (_) {
      // Error state is rendered by the active tab.
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(shareMarketSummaryProvider).valueOrNull;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.navyDeep,
        appBar: AppBar(
          backgroundColor: AppColors.navyDeep,
          foregroundColor: Colors.white,
          flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.shareMarket,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (summary != null)
                Text(
                  '${Money.formatEtb(summary.price)}  ·  '
                  '${summary.marketOpen ? context.l10n.marketOpen : context.l10n.marketClosedTitle}',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: context.l10n.refresh,
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.gold,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: [
              Tab(
                key: const Key('market-tab-chart'),
                icon: const Icon(Icons.candlestick_chart, size: 20),
                text: context.l10n.marketChartTab,
              ),
              Tab(
                key: const Key('market-tab-about'),
                icon: const Icon(Icons.info_outline, size: 20),
                text: context.l10n.marketAboutTab,
              ),
              Tab(
                key: const Key('market-tab-trade'),
                icon: const Icon(Icons.swap_horiz, size: 20),
                text: context.l10n.marketTradeTab,
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              const OfflineBanner(),
              Expanded(
                child: TabBarView(
                  children: [
                    _MarketChartTab(
                      interval: _interval,
                      onIntervalChanged: (value) =>
                          setState(() => _interval = value),
                      onRefresh: _refresh,
                    ),
                    _MarketAboutTab(onRefresh: _refresh),
                    _MarketTradeTab(onRefresh: _refresh),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarketChartTab extends ConsumerWidget {
  const _MarketChartTab({
    required this.interval,
    required this.onIntervalChanged,
    required this.onRefresh,
  });

  final String interval;
  final ValueChanged<String> onIntervalChanged;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(shareMarketSummaryProvider);
    final holding = ref.watch(shareHoldingSummaryProvider).valueOrNull;
    final candlesAsync = ref.watch(
      shareCandlesProvider((interval: interval, from: null, to: null)),
    );
    final offline = ref.watch(isOfflineProvider);
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.gold,
      backgroundColor: AppColors.navyDeep,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
        children: [
          summaryAsync.when(
            data: (summary) => _MarketHeader(summary: summary),
            loading: () => const _DarkShimmer(height: 184),
            error: (error, _) => _DarkErrorPanel(
              error: error,
              onRetry: () => ref.invalidate(shareMarketSummaryProvider),
              offline: offline,
            ),
          ),
          if (holding != null) ...[
            const SizedBox(height: 10),
            HoldingStrip(
              holding: holding,
              dark: true,
              onTap: () => context.push('/market/requests'),
            ),
          ],
          const SizedBox(height: 12),
          _IntervalSelector(interval: interval, onChanged: onIntervalChanged),
          const SizedBox(height: 10),
          candlesAsync.when(
            data: (candles) {
              if (candles.candles.isEmpty) {
                return _DarkEmptyPanel(onRefresh: onRefresh);
              }
              final avg = double.tryParse(holding?.averageBuyPrice ?? '');
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CandlestickChart(
                    key: const Key('market-candlestick-chart'),
                    candles: candles.candles,
                    height: 360,
                    interval: interval,
                    averageBuyPrice: avg,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 13, color: _muted),
                      const SizedBox(width: 5),
                      Text(
                        context.l10n.marketAutoRefresh,
                        style: const TextStyle(color: _muted, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              );
            },
            loading: () => const _DarkShimmer(height: 360),
            error: (error, _) => _DarkErrorPanel(
              error: error,
              onRetry: () => ref.invalidate(shareCandlesProvider),
              offline: offline,
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketHeader extends StatelessWidget {
  const _MarketHeader({required this.summary});

  final ShareMarketSummary summary;

  @override
  Widget build(BuildContext context) {
    final up = summary.change24hPercent >= 0;
    final changeColor = up ? const Color(0xFF7CE0B0) : const Color(0xFFFF8A80);
    final changeText =
        '${up ? '+' : ''}${summary.change24hPercent.toStringAsFixed(2)}%';
    final basis = summary.priceBasis == 'computed'
        ? context.l10n.marketPriceBasisComputed
        : context.l10n.marketPriceBasisOffer;
    final lastUpdate = summary.lastPriceUpdate ?? summary.asOf;
    return Container(
      key: const Key('market-price-header'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _panelBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.sharePriceLabel,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            Money.formatEtb(summary.price),
                            key: const Key('market-live-price'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: changeColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  up ? Icons.trending_up : Icons.trending_down,
                                  size: 13,
                                  color: changeColor,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  changeText,
                                  style: TextStyle(
                                    color: changeColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      context.l10n.aboutPriceBasis,
                      style: const TextStyle(color: _muted, fontSize: 9),
                    ),
                    Text(
                      basis,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!summary.marketOpen) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.alert.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_clock,
                    color: Color(0xFFFFB4A8),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.l10n.marketClosedBanner,
                      style: const TextStyle(
                        color: Color(0xFFFFD7D0),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _HeaderStat(
                label: context.l10n.marketHigh24h,
                value: Money.formatEtb(summary.high24h),
              ),
              _HeaderStat(
                label: context.l10n.marketLow24h,
                value: Money.formatEtb(summary.low24h),
              ),
              _HeaderStat(
                label: context.l10n.marketVolume24h,
                value: '${summary.volume24h}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _ChangePill(
                label: context.l10n.marketChange7d,
                value: summary.change7dPercent,
              ),
              const SizedBox(width: 8),
              _ChangePill(
                label: context.l10n.marketChange30d,
                value: summary.change30dPercent,
              ),
              const Spacer(),
              if (lastUpdate != null)
                Flexible(
                  child: Text(
                    AddisTime.format(lastUpdate),
                    textAlign: TextAlign.right,
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangePill extends StatelessWidget {
  const _ChangePill({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final up = value >= 0;
    final color = up ? const Color(0xFF7CE0B0) : const Color(0xFFFF8A80);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label  ${up ? '+' : ''}${value.toStringAsFixed(2)}%',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _IntervalSelector extends StatelessWidget {
  const _IntervalSelector({required this.interval, required this.onChanged});

  final String interval;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    String label(BuildContext context, String value) => switch (value) {
      '15m' => context.l10n.interval15m,
      '1h' => context.l10n.interval1h,
      '4h' => context.l10n.interval4h,
      '1D' => context.l10n.interval1d,
      '1W' => context.l10n.interval1w,
      _ => value,
    };
    return Row(
      children: [
        for (final value in _MarketScreenState.intervals)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Material(
                color: interval == value
                    ? AppColors.gold
                    : const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  key: Key('market-interval-$value'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onChanged(value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Text(
                        label(context, value),
                        style: TextStyle(
                          color: interval == value
                              ? AppColors.navyDeep
                              : Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DarkShimmer extends StatelessWidget {
  const _DarkShimmer({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _panelBorder),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: AppColors.gold,
          ),
        ),
      ),
    );
  }
}

class _DarkErrorPanel extends StatelessWidget {
  const _DarkErrorPanel({
    required this.error,
    required this.onRetry,
    required this.offline,
  });

  final Object error;
  final VoidCallback onRetry;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final message = failureMessage(context, FailureMapper.from(error));
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _panelBorder),
      ),
      child: Column(
        children: [
          Icon(
            offline ? Icons.cloud_off : Icons.error_outline,
            color: AppColors.gold,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            offline ? context.l10n.offlineBanner : message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.gold,
              side: const BorderSide(color: AppColors.gold),
            ),
            child: Text(context.l10n.tryAgain),
          ),
        ],
      ),
    );
  }
}

class _DarkEmptyPanel extends StatelessWidget {
  const _DarkEmptyPanel({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _panelBorder),
      ),
      child: Column(
        children: [
          const Icon(Icons.show_chart, color: _muted, size: 40),
          const SizedBox(height: 12),
          Text(
            context.l10n.marketNoData,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.marketNoDataBody,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onRefresh,
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.gold),
            child: Text(context.l10n.refresh),
          ),
        ],
      ),
    );
  }
}

class _MarketAboutTab extends ConsumerWidget {
  const _MarketAboutTab({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aboutAsync = ref.watch(shareAboutProvider);
    final offline = ref.watch(isOfflineProvider);
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.gold,
      backgroundColor: AppColors.navyDeep,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
        children: [
          aboutAsync.when(
            data: (about) => _AboutBody(about: about),
            loading: () => const _DarkShimmer(height: 420),
            error: (error, _) => _DarkErrorPanel(
              error: error,
              onRetry: () => ref.invalidate(shareAboutProvider),
              offline: offline,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutBody extends StatelessWidget {
  const _AboutBody({required this.about});

  final ShareAbout about;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final basis = about.priceBasis == 'computed'
        ? l10n.marketPriceBasisComputed
        : l10n.marketPriceBasisOffer;
    final basisExplain = about.priceBasis == 'computed'
        ? l10n.aboutBasisComputedExplain
        : l10n.aboutBasisOfferExplain;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          key: const Key('about-header'),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F3278), _panel],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _panelBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.account_balance,
                    color: AppColors.gold,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.aboutTitle(about.name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InfoIcon(message: l10n.aboutDataNote),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l10n.aboutLivePrice,
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                Money.formatEtb(about.livePrice),
                key: const Key('about-live-price'),
                style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.aboutDataNote,
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _AboutSection(
          title: l10n.aboutTitle(about.name),
          children: [
            _AboutRow(
              label: l10n.aboutAuthorizedShares,
              value: '${about.authorizedShares}',
              tooltip: l10n.aboutAuthorizedExplain,
            ),
            _AboutRow(
              label: l10n.aboutOfferedShares,
              value: '${about.offeredShares}',
              tooltip: l10n.aboutOfferedExplain,
            ),
            _AboutRow(
              label: l10n.aboutSoldShares,
              value: '${about.soldShares}',
              tooltip: l10n.aboutSoldExplain,
            ),
            _AboutRow(
              label: l10n.aboutCirculatingShares,
              value: '${about.circulatingShares}',
              tooltip: l10n.aboutCirculatingExplain,
            ),
            _AboutRow(
              label: l10n.aboutAvailableShares,
              value: '${about.availableShares}',
              tooltip: l10n.aboutAvailableExplain,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _AboutSection(
          title: l10n.sharePriceLabel,
          children: [
            _AboutRow(
              label: l10n.aboutOfferPrice,
              value: Money.formatEtb(about.offerPrice),
              tooltip: l10n.aboutOfferPriceExplain,
            ),
            _AboutRow(
              label: l10n.aboutLivePrice,
              value: Money.formatEtb(about.livePrice),
              tooltip: l10n.aboutLivePriceExplain,
            ),
            _AboutRow(
              label: l10n.aboutPriceBasis,
              value: basis,
              tooltip: basisExplain,
            ),
            _AboutRow(
              label: l10n.aboutLastUpdated,
              value: _when(about.lastPriceUpdate ?? about.lastUpdatedAt),
              tooltip: l10n.aboutLastUpdateExplain,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _AboutSection(
          title: l10n.holdingValue,
          children: [
            _AboutRow(
              label: l10n.aboutPooledCash,
              value: Money.formatEtb(about.pooledCash),
              tooltip: l10n.aboutPooledCashExplain,
            ),
            _AboutRow(
              label: l10n.aboutNetOtherAssets,
              value: Money.formatEtb(about.netOtherAssets),
              tooltip: l10n.aboutOtherAssetsExplain,
            ),
            _AboutRow(
              label: l10n.aboutTotalNav,
              value: Money.formatEtb(about.totalNav),
              tooltip: l10n.aboutNavFormula,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _panelBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Explain(
                icon: Icons.account_balance_wallet_outlined,
                text: l10n.aboutPooledCashExplain,
              ),
              const SizedBox(height: 10),
              _Explain(
                icon: Icons.apartment_outlined,
                text: l10n.aboutOtherAssetsExplain,
              ),
              const SizedBox(height: 10),
              _Explain(
                icon: Icons.calculate_outlined,
                text: l10n.aboutNavFormula,
              ),
              const SizedBox(height: 10),
              _Explain(icon: Icons.price_change_outlined, text: basisExplain),
            ],
          ),
        ),
      ],
    );
  }

  static String _when(DateTime? time) {
    return time == null ? '—' : AddisTime.format(time);
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _panelBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.label,
    required this.value,
    required this.tooltip,
  });

  final String label;
  final String value;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          const SizedBox(width: 4),
          InfoIcon(message: tooltip, color: const Color(0x66FFFFFF)),
          const Spacer(),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Explain extends StatelessWidget {
  const _Explain({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.gold, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _MarketTradeTab extends ConsumerWidget {
  const _MarketTradeTab({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final verified = profile?.isVerified ?? false;
    final summary = ref.watch(shareMarketSummaryProvider).valueOrNull;
    final about = ref.watch(shareAboutProvider).valueOrNull;
    final holding = ref.watch(shareHoldingSummaryProvider).valueOrNull;
    final requestsAsync = ref.watch(myTradeRequestsProvider);
    final offline = ref.watch(isOfflineProvider);
    final marketOpen = summary?.marketOpen ?? true;

    void startTrade(TradeType type) {
      if (!verified) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.notVerifiedError)));
        return;
      }
      if (!marketOpen) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.marketClosedError)));
        return;
      }
      context.push('/market/request/${tradeTypeValue(type)}');
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.gold,
      backgroundColor: AppColors.navyDeep,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
        children: [
          if (!marketOpen)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.alert.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.alert.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_clock,
                    color: Color(0xFFFFB4A8),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.marketClosedTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.l10n.marketClosedBanner,
                          style: const TextStyle(
                            color: Color(0xFFFFD7D0),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (holding != null) ...[
            HoldingStrip(holding: holding, dark: true),
            const SizedBox(height: 12),
          ] else if (offline) ...[
            const _OfflineHint(),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _TradeButton(
                  key: const Key('trade-buy-button'),
                  label: context.l10n.tradeBuyShares,
                  icon: Icons.add_shopping_cart,
                  color: AppColors.gold,
                  foreground: AppColors.navyDeep,
                  onTap: () => startTrade(TradeType.buy),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TradeButton(
                  key: const Key('trade-sell-button'),
                  label: context.l10n.tradeSellShares,
                  icon: Icons.sell_outlined,
                  color: const Color(0xFF143B84),
                  foreground: Colors.white,
                  onTap: () => startTrade(TradeType.sell),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.tradeFinalPriceNote,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
          if (about != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniInfo(
                    label: context.l10n.tradeAvailableToBuy,
                    value: '${about.availableShares}',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniInfo(
                    label: context.l10n.tradeSharesYouHold,
                    value: '${holding?.shares ?? 0}',
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.tradeMyRequests,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/market/requests'),
                child: Text(
                  context.l10n.marketTradeTab,
                  style: const TextStyle(color: AppColors.gold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          requestsAsync.when(
            data: (list) {
              final items = list.items.take(5).toList();
              if (items.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _panelBorder),
                  ),
                  child: Center(
                    child: Text(
                      context.l10n.tradeNoRequests,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final request in items) ...[
                    TradeRequestCard(
                      request: request,
                      dark: true,
                      onTap: () =>
                          context.push('/market/requests/${request.id}'),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
            loading: () => const _DarkShimmer(height: 96),
            error: (error, _) => _DarkErrorPanel(
              error: error,
              onRetry: () => ref.invalidate(myTradeRequestsProvider),
              offline: offline,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineHint extends StatelessWidget {
  const _OfflineHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.darkGold.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, color: AppColors.gold, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.offlineBanner,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TradeButton extends StatelessWidget {
  const _TradeButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: foreground, size: 18),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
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

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _panelBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
