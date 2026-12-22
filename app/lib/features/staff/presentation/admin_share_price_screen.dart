import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/live_price_badge.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_change_indicator.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_history_list.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class AdminSharePriceScreen extends ConsumerStatefulWidget {
  const AdminSharePriceScreen({super.key});
  @override
  ConsumerState<AdminSharePriceScreen> createState() => _State();
}

class _State extends ConsumerState<AdminSharePriceScreen> {
  bool _busy = false;
  final _hoursCtrl = TextEditingController();

  @override
  void dispose() {
    _hoursCtrl.dispose();
    super.dispose();
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _err(Object e) {
    final text = e is PostgrestException ? e.message : e.toString();
    const marker = 'validation_failed:';
    if (text.contains(marker)) {
      var message = text.substring(text.indexOf(marker) + marker.length).trim();
      final suffix = message.indexOf(RegExp('[,)]}'));
      if (suffix != -1) message = message.substring(0, suffix).trim();
      if (message.endsWith('}')) {
        message = message.substring(0, message.length - 1).trim();
      }
      if (message.startsWith('"') && message.endsWith('"')) {
        message = message.substring(1, message.length - 1);
      }
      _msg(message.isEmpty ? 'Invalid price setting.' : message);
      return;
    }
    if (text.toLowerCase().contains('forbidden') ||
        (e is PostgrestException && e.code == '42501')) {
      _msg('No permission to change price settings.');
      return;
    }
    _msg(failureMessage(context, FailureMapper.from(e)));
  }

  void _refreshPrice() {
    ref
      ..invalidate(sharePricingProvider)
      ..invalidate(sharePriceHistoryProvider)
      ..invalidate(priceChangeProvider)
      ..invalidate(shareStateControllerProvider)
      ..invalidate(shareReportProvider);
  }

  Future<void> _publishNow() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .publishSharePrice(reason: 'manual_publish');
      _refreshPrice();
      if (mounted) _msg('Share price published.');
    } catch (e) {
      if (mounted) _err(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setOfferPrice() async {
    final price = TextEditingController();
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set offer price'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'New offer price (ETB)',
                ),
                validator: (v) => ((double.tryParse(v?.trim() ?? '') ?? 0) > 0)
                    ? null
                    : 'Enter positive price',
              ),
              TextFormField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false)
                Navigator.pop(ctx, true);
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .setOfferPrice(
            newPrice: double.parse(price.text.trim()).toStringAsFixed(2),
            reason: reason.text.trim(),
          );
      _refreshPrice();
      if (mounted) _msg('Offer price updated by admin.');
    } catch (e) {
      if (mounted) _err(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveHours(int hours) async {
    if (hours < 0 || hours > 168) {
      _msg('Hours must be 0 (live) to 168.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .updateSetting(key: 'price_update_hours', value: hours);
      _refreshPrice();
      if (mounted) {
        _msg(
          hours == 0
              ? 'Live price enabled (updates on every change).'
              : 'Price update hours saved ($hours h).',
        );
      }
    } catch (e) {
      if (mounted) _err(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pricing = ref.watch(sharePricingProvider);
    final change = ref.watch(priceChangeProvider).valueOrNull;
    final history = ref.watch(sharePriceHistoryProvider(30));
    return Scaffold(
      appBar: AppBar(title: const Text('Share Price')),
      body: BrandedPageBackground(
        child: pricing.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Text(failureMessage(context, FailureMapper.from(e))),
          ),
          data: (p) {
            _hoursCtrl.text = _hoursCtrl.text.isEmpty
                ? '${p.priceUpdateHours}'
                : _hoursCtrl.text;
            final next = p.nextUpdateAt;
            final last = p.lastPublishedAt ?? p.asOf;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Current published price',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            LivePriceBadge(live: p.liveMode),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          Money.formatEtb(p.computedPrice),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (change != null) ...[
                          const SizedBox(height: 6),
                          PriceChangeIndicator(change: change),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'Basis: ${p.priceBasis == 'offer' ? 'Offer price (sold shares = 0)' : '(Pooled cash + net other assets) / sold shares (rounded half up)'}',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'If published now the price would be: ${Money.formatEtb(p.livePreviewPrice ?? p.computedPrice)} (${p.livePreviewBasis ?? p.priceBasis})',
                        ),
                        const SizedBox(height: 8),
                        _row('Pooled cash', Money.formatEtb(p.pooledCash)),
                        _row(
                          'Other net assets',
                          Money.formatEtb(p.netOtherAssets),
                        ),
                        _row('Sold shares', '${p.soldShares}'),
                        _row('Offer price', Money.formatEtb(p.offerPrice)),
                        _row('Last published', last.toLocal().toString()),
                        if (p.liveMode)
                          _row('Update mode', 'Live (updates on every change)')
                        else
                          _row(
                            'Next update at',
                            next == null ? '-' : '${next.toLocal()}',
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Price update hours',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hours in const [0, 1, 6, 12, 24, 48])
                              OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => _saveHours(hours),
                                child: Text(
                                  hours == 0
                                      ? 'Live (updates on every change)'
                                      : '${hours}h',
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _hoursCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Custom hours (0-168, 0 = live)',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: _busy
                                  ? null
                                  : () {
                                      final h = int.tryParse(
                                        _hoursCtrl.text.trim(),
                                      );
                                      if (h != null)
                                        _saveHours(h);
                                      else
                                        _msg('Enter a number');
                                    },
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _busy ? null : _publishNow,
                          icon: const Icon(Icons.publish_outlined),
                          label: const Text('Publish price now'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _setOfferPrice,
                          icon: const Icon(Icons.price_change_outlined),
                          label: const Text('Set offer price (approval)'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Share price history',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                history.when(
                  data: (points) => PriceHistoryList(points: points),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) =>
                      Text(failureMessage(context, FailureMapper.from(e))),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(child: Text(k)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
