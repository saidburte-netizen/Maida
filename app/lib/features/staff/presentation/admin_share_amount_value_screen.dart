import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';
import 'package:maida_sacco/features/staff/presentation/widgets/confirmation_sheet.dart';

/// Admin editor for the real share amount (total shares) and its total value.
/// The value per share is derived from total value / total shares and drives
/// the dashboard price, chart snapshots and reports.
class AdminShareAmountValueScreen extends ConsumerStatefulWidget {
  const AdminShareAmountValueScreen({super.key});

  @override
  ConsumerState<AdminShareAmountValueScreen> createState() => _State();
}

class _State extends ConsumerState<AdminShareAmountValueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _sharesCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  bool _busy = false;
  bool _seeded = false;
  bool _seeding = false;
  String? _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _sharesCtrl.addListener(_onChanged);
    _valueCtrl.addListener(_onChanged);
  }

  @override
  void dispose() {
    _sharesCtrl
      ..removeListener(_onChanged)
      ..dispose();
    _valueCtrl
      ..removeListener(_onChanged)
      ..dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (_seeding || _busy || !mounted) return;
    setState(() => _idempotencyKey = null);
  }

  void _seedFrom(SharePricing pricing) {
    if (_seeded) return;
    _seeding = true;
    _sharesCtrl.text = '${pricing.authorizedShares}';
    final totalValue = Money.multiply(
      Money.parse(pricing.computedPrice),
      pricing.authorizedShares,
    );
    _valueCtrl.text = totalValue.toStringAsFixed(2);
    _seeding = false;
    _seeded = true;
  }

  void _msg(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(Object error) {
    final raw = error is PostgrestException ? error.message : error.toString();
    const marker = 'validation_failed:';
    final markerIndex = raw.toLowerCase().indexOf(marker);
    if (markerIndex != -1) {
      var message = raw.substring(markerIndex + marker.length).trim();
      final suffix = message.indexOf(RegExp('["}]'));
      if (suffix != -1) message = message.substring(0, suffix).trim();
      _msg(message.isEmpty ? context.l10n.tradeActionFailed : message);
      return;
    }
    if (raw.toLowerCase().contains('forbidden') ||
        (error is PostgrestException && error.code == '42501')) {
      _msg(context.l10n.unauthorizedError);
      return;
    }
    _msg(failureMessage(context, FailureMapper.from(error)));
  }

  void _refresh() {
    ref
      ..invalidate(shareStateControllerProvider)
      ..invalidate(shareHistoryProvider)
      ..invalidate(sharePricingProvider)
      ..invalidate(sharePriceHistoryProvider)
      ..invalidate(priceChangeProvider)
      ..invalidate(shareReportProvider)
      ..invalidate(holdingsProvider)
      ..invalidate(shareMarketSummaryProvider)
      ..invalidate(shareAboutProvider)
      ..invalidate(shareCandlesProvider)
      ..invalidate(sharePreviewCandlesProvider);
  }

  ({int? shares, Decimal? total, Decimal? price, Decimal? effective})
  get _preview {
    final shares = int.tryParse(_sharesCtrl.text.trim());
    Decimal? total;
    try {
      total = Money.parse(_valueCtrl.text.trim());
    } catch (_) {
      total = null;
    }
    if (shares == null ||
        shares <= 0 ||
        total == null ||
        total <= Decimal.zero) {
      return (shares: shares, total: total, price: null, effective: null);
    }
    final price = (total / Decimal.fromInt(shares))
        .toDecimal(scaleOnInfinitePrecision: 6)
        .round(scale: 2);
    return (
      shares: shares,
      total: total,
      price: price,
      effective: price * Decimal.fromInt(shares),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final shares = int.parse(_sharesCtrl.text.trim());
    final total = Money.parse(_valueCtrl.text.trim());
    final reason = _reasonCtrl.text.trim();
    final preview = _preview;
    if (preview.price == null) return;
    final l10n = context.l10n;
    final confirmed = await showConfirmationSheet(
      context,
      title: l10n.shareAmountConfirmTitle,
      rows: [
        (label: l10n.shareAmountTotalShares, value: '$shares'),
        (
          label: l10n.shareAmountTotalValue,
          value: Money.formatDecimalEtb(total),
        ),
        (
          label: l10n.shareAmountPricePreview,
          value: Money.formatDecimalEtb(preview.price!),
        ),
        (label: l10n.reason, value: reason),
      ],
    );
    if (!confirmed || !mounted || _busy) return;

    _idempotencyKey ??= Idempotency.next();
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(staffRepositoryProvider)
          .adminSetShareAmountAndValue(
            totalShares: shares,
            totalValue: total.toStringAsFixed(2),
            reason: reason,
            idempotencyKey: _idempotencyKey!,
          );
      if (!mounted) return;
      _idempotencyKey = null;
      _seeding = true;
      _sharesCtrl.text = '${result.authorizedShares}';
      _valueCtrl.text = result.totalValue;
      _reasonCtrl.clear();
      _seeding = false;
      _refresh();
      _msg(l10n.shareAmountUpdated);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pricing = ref.watch(sharePricingProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminShareAmountValueTitle)),
      body: BrandedPageBackground(
        child: pricing.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                failureMessage(context, FailureMapper.from(error)),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (p) {
            _seedFrom(p);
            final preview = _preview;
            final currentTotalValue = Money.multiply(
              Money.parse(p.computedPrice),
              p.authorizedShares,
            );
            return RefreshIndicator(
              onRefresh: () async => _refresh(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.adminShareAmountValueTitle,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(l10n.shareAmountIntro),
                          const SizedBox(height: 12),
                          _row(
                            l10n.sharePriceLabel,
                            Money.formatEtb(p.computedPrice),
                          ),
                          _row(
                            l10n.shareAmountTotalShares,
                            '${p.authorizedShares}',
                          ),
                          _row(l10n.soldShares, '${p.soldShares}'),
                          _row(l10n.remainingShares, '${p.availableShares}'),
                          _row(
                            l10n.shareAmountEffectiveValue,
                            Money.formatDecimalEtb(currentTotalValue),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              key: const Key('share-amount-shares'),
                              controller: _sharesCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l10n.shareAmountTotalShares,
                                border: const OutlineInputBorder(),
                              ),
                              validator: (raw) {
                                final parsed = int.tryParse((raw ?? '').trim());
                                if (parsed == null || parsed <= 0) {
                                  return l10n.shareAmountValidationShares;
                                }
                                if (parsed < p.soldShares) {
                                  return l10n.shareAmountBelowSold;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('share-amount-value'),
                              controller: _valueCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l10n.shareAmountTotalValue,
                                border: const OutlineInputBorder(),
                              ),
                              validator: (raw) {
                                try {
                                  final parsed = Decimal.parse(
                                    (raw ?? '').trim(),
                                  );
                                  return parsed > Decimal.zero
                                      ? null
                                      : l10n.shareAmountValidationValue;
                                } catch (_) {
                                  return l10n.shareAmountValidationValue;
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('share-amount-reason'),
                              controller: _reasonCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.reason,
                                border: const OutlineInputBorder(),
                              ),
                              validator: (raw) => (raw ?? '').trim().isEmpty
                                  ? l10n.shareAmountReasonRequired
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  children: [
                                    _row(
                                      l10n.shareAmountPricePreview,
                                      preview.price == null
                                          ? '—'
                                          : Money.formatDecimalEtb(
                                              preview.price!,
                                            ),
                                    ),
                                    _row(
                                      l10n.shareAmountEffectiveValue,
                                      preview.effective == null
                                          ? '—'
                                          : Money.formatDecimalEtb(
                                              preview.effective!,
                                            ),
                                    ),
                                    if (preview.shares != null &&
                                        preview.shares! >= p.soldShares)
                                      _row(
                                        l10n.remainingShares,
                                        '${preview.shares! - p.soldShares}',
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.shareAmountHelp,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              key: const Key('share-amount-submit'),
                              onPressed: _busy ? null : _save,
                              icon: _busy
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined),
                              label: Text(l10n.shareAmountSave),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
