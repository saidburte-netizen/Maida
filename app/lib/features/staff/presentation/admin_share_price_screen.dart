import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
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
  void _err(Object e) => _msg(failureMessage(context, FailureMapper.from(e)));

  Future<void> _publishNow() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .publishSharePrice(reason: 'manual_publish');
      ref.invalidate(sharePricingProvider);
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
      ref.invalidate(sharePricingProvider);
      ref.invalidate(sharePricingProvider);
      if (mounted) _msg('Offer price updated by admin.');
    } catch (e) {
      if (mounted) _err(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveHours(int hours) async {
    if (hours < 1 || hours > 168) {
      _msg('Hours must be 1 to 168.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .updateSetting(key: 'price_update_hours', value: hours);
      ref.invalidate(sharePricingProvider);
      if (mounted) _msg('Price update hours saved ($hours h).');
    } catch (e) {
      if (mounted) _err(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pricing = ref.watch(sharePricingProvider);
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
            final nextText = next == null ? '-' : '${next.toLocal()}';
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
                        Text(
                          'Current published price',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ETB ${Money.formatEtb(p.computedPrice)}',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Basis: ${p.priceBasis == 'offer' ? 'Offer price (sold shares = 0)' : '(Pooled cash + net other assets) / sold shares (rounded half up)'}',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'If published now the price would be: ETB ${Money.formatEtb(p.livePreviewPrice ?? p.computedPrice)} (${p.livePreviewBasis ?? p.priceBasis})',
                        ),
                        const SizedBox(height: 8),
                        _row(
                          'Pooled cash',
                          'ETB ${Money.formatEtb(p.pooledCash)}',
                        ),
                        _row(
                          'Other net assets',
                          'ETB ${Money.formatEtb(p.netOtherAssets)}',
                        ),
                        _row('Sold shares', '${p.soldShares}'),
                        _row(
                          'Offer price',
                          'ETB ${Money.formatEtb(p.offerPrice)}',
                        ),
                        _row('Last published', last.toLocal().toString()),
                        _row('Next update at', nextText),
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
                          children: [1, 6, 12, 24, 48]
                              .map(
                                (h) => OutlinedButton(
                                  onPressed: _busy ? null : () => _saveHours(h),
                                  child: Text('${h}h'),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _hoursCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Custom hours (1-168)',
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
