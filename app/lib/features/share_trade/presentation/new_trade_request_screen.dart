import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/holding_strip.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

class NewTradeRequestScreen extends ConsumerStatefulWidget {
  const NewTradeRequestScreen({required this.type, super.key});

  final TradeType type;

  @override
  ConsumerState<NewTradeRequestScreen> createState() =>
      _NewTradeRequestScreenState();
}

class _NewTradeRequestScreenState extends ConsumerState<NewTradeRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');
  final String _idempotencyKey = Idempotency.next();
  int _count = 1;
  bool _submitting = false;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _setCount(int value) {
    final next = value < 0 ? 0 : value;
    setState(() => _count = next);
    _quantity.text = '$next';
    _quantity.selection = TextSelection.collapsed(
      offset: _quantity.text.length,
    );
  }

  Future<void> _submit(int limit) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_count <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.positiveNumber)));
      return;
    }
    if (limit > 0 && _count > limit) {
      final message = widget.type == TradeType.sell
          ? context.l10n.tradeInsufficientShares
          : context.l10n.insufficientSharesError;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() => _submitting = true);
    try {
      final request = await ref
          .read(shareTradeRepositoryProvider)
          .createRequest(
            type: tradeTypeValue(widget.type),
            shares: _count,
            idempotencyKey: _idempotencyKey,
          );
      if (!mounted) return;
      refreshShareTradeData(ref);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.tradeRequestSent)));
      context.pushReplacement('/market/requests/${request.id}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${context.l10n.tradeRequestFailed} '
            '${failureMessage(context, FailureMapper.from(error))}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBuy = widget.type == TradeType.buy;
    final summaryAsync = ref.watch(shareMarketSummaryProvider);
    final holding = ref.watch(shareHoldingSummaryProvider).valueOrNull;
    final about = ref.watch(shareAboutProvider).valueOrNull;
    final profile = ref.watch(profileProvider).valueOrNull;
    final verified = profile?.isVerified ?? false;
    final offline = ref.watch(isOfflineProvider);
    final summary = summaryAsync.valueOrNull;
    final price = summary?.price ?? '0.00';
    final limit = isBuy
        ? (about?.availableShares ?? 0)
        : (holding?.shares ?? 0);
    final marketOpen = summary?.marketOpen ?? true;
    final canSubmit =
        !_submitting &&
        !offline &&
        verified &&
        marketOpen &&
        summary != null &&
        limit > 0;
    final total = Money.formatDecimalEtb(
      Money.multiply(Money.parse(price), _count < 0 ? 0 : _count),
    );

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Text(
          isBuy
              ? context.l10n.tradeNewBuyRequest
              : context.l10n.tradeNewSellRequest,
        ),
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: Column(
            children: [
              const OfflineBanner(),
              Expanded(
                child: summaryAsync.when(
                  data: (summary) => SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!marketOpen)
                            _Banner(
                              key: const Key('new-trade-market-closed'),
                              icon: Icons.lock_clock,
                              color: AppColors.alert,
                              text: context.l10n.marketClosedBanner,
                            ),
                          if (!verified) ...[
                            if (!marketOpen) const SizedBox(height: 10),
                            _Banner(
                              icon: Icons.verified_user_outlined,
                              color: AppColors.darkGold,
                              text: context.l10n.notVerifiedError,
                            ),
                          ],
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      TradeTypeBadge(type: widget.type),
                                      const Spacer(),
                                      if (!summary.marketOpen)
                                        Text(
                                          context.l10n.marketClosedTitle,
                                          style: const TextStyle(
                                            color: AppColors.alert,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    context.l10n.tradeLivePrice,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    Money.formatEtb(summary.price),
                                    key: const Key('new-trade-live-price'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          color: AppColors.navy,
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    context.l10n.tradeFinalPriceNote,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (holding != null) ...[
                            const SizedBox(height: 12),
                            HoldingStrip(holding: holding),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            context.l10n.tradeQuantity,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isBuy
                                ? context.l10n.tradeBuyingLimitNote
                                : context.l10n.tradeSellingLimitNote,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              IconButton.filledTonal(
                                key: const Key('new-trade-minus'),
                                onPressed: _submitting || _count <= 0
                                    ? null
                                    : () => _setCount(_count - 1),
                                icon: const Icon(Icons.remove),
                                tooltip: context.l10n.back,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  key: const Key('new-trade-quantity'),
                                  controller: _quantity,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  enabled: !_submitting,
                                  textAlign: TextAlign.center,
                                  decoration: InputDecoration(
                                    labelText: context.l10n.tradeShares,
                                    helperText:
                                        '${isBuy ? context.l10n.tradeAvailableToBuy : context.l10n.tradeSharesYouHold}: $limit',
                                  ),
                                  onChanged: (value) {
                                    final parsed = int.tryParse(value) ?? 0;
                                    setState(() => _count = parsed);
                                  },
                                  validator: (value) {
                                    final parsed =
                                        int.tryParse(value ?? '') ?? 0;
                                    if (parsed <= 0) {
                                      return context.l10n.positiveNumber;
                                    }
                                    if (limit > 0 && parsed > limit) {
                                      return isBuy
                                          ? context.l10n.insufficientSharesError
                                          : context
                                                .l10n
                                                .tradeInsufficientShares;
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                key: const Key('new-trade-plus'),
                                onPressed: _submitting || _count >= limit
                                    ? null
                                    : () => _setCount(_count + 1),
                                icon: const Icon(Icons.add),
                                tooltip: context.l10n.next,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (limit > 0)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _submitting
                                    ? null
                                    : () => _setCount(limit),
                                child: Text(
                                  '${context.l10n.tradeShares}: $limit',
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          Card(
                            color: AppColors.tint,
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          context.l10n.tradeEstimatedTotal,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                      ),
                                      Text(
                                        total,
                                        key: const Key(
                                          'new-trade-estimated-total',
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: AppColors.navy,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    context.l10n.tradeEstimatedNote,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            key: const Key('new-trade-submit'),
                            onPressed: canSubmit ? () => _submit(limit) : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: AppColors.navyDeep,
                              minimumSize: const Size.fromHeight(50),
                            ),
                            icon: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.navyDeep,
                                    ),
                                  )
                                : const Icon(Icons.send),
                            label: Text(context.l10n.tradeSendRequest),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            context.l10n.tradeFinalPriceNote,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ShimmerBox(height: 140),
                        SizedBox(height: 12),
                        ShimmerBox(height: 180),
                      ],
                    ),
                  ),
                  error: (error, _) => AppErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(shareMarketSummaryProvider),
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

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.color,
    required this.text,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
