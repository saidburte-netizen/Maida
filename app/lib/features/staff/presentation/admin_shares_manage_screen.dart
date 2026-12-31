import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/live_price_badge.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_change_indicator.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

class AdminSharesManageScreen extends ConsumerStatefulWidget {
  const AdminSharesManageScreen({super.key});
  @override
  ConsumerState<AdminSharesManageScreen> createState() => _State();
}

class _State extends ConsumerState<AdminSharesManageScreen> {
  bool _busy = false;
  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  void _err(Object e) => _msg(failureMessage(context, FailureMapper.from(e)));

  void _refreshPrice() {
    ref
      ..invalidate(sharePricingProvider)
      ..invalidate(sharePriceHistoryProvider)
      ..invalidate(priceChangeProvider)
      ..invalidate(shareStateControllerProvider)
      ..invalidate(shareReportProvider);
  }

  Future<void> _addShares() async {
    final amount = TextEditingController();
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add shares'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Additional shares',
                ),
                validator: (v) => ((int.tryParse(v?.trim() ?? '') ?? 0) > 0)
                    ? null
                    : 'Enter a positive number',
              ),
              TextFormField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Reason required' : null,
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm'),
        content: Text(
          'Request ${amount.text.trim()} additional shares?\nThis will go to approvals (maker-checker).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(staffRepositoryProvider)
          .increaseAuthorizedShares(
            additional: int.parse(amount.text.trim()),
            reason: reason.text.trim(),
          );
      _refreshPrice();
      if (mounted)
        _msg(
          'Share increase submitted. Waiting for approval by another authorized person.',
        );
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
    return Scaffold(
      appBar: AppBar(title: const Text('Shares')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _addShares,
        icon: const Icon(Icons.add),
        label: const Text('Add shares'),
      ),
      body: BrandedPageBackground(
        child: RefreshIndicator(
          onRefresh: () async => _refreshPrice(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              pricing.when(
                data: (p) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Share overview',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            LivePriceBadge(live: p.liveMode),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _row('Authorized', '${p.authorizedShares}'),
                        _row('Sold', '${p.soldShares}'),
                        _row('Available', '${p.availableShares}'),
                        _row('Share price', Money.formatEtb(p.computedPrice)),
                        _row(
                          context.l10n.shareAmountTotalValue,
                          Money.formatDecimalEtb(
                            Money.multiply(
                              Money.parse(p.computedPrice),
                              p.authorizedShares,
                            ),
                          ),
                        ),
                        if (change != null) ...[
                          const SizedBox(height: 6),
                          PriceChangeIndicator(change: change),
                        ],
                      ],
                    ),
                  ),
                ),
                loading: () => const LinearProgressIndicator(),
                error: (e, _) =>
                    Text(failureMessage(context, FailureMapper.from(e))),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('open-share-amount-value'),
                onPressed: _busy
                    ? null
                    : () => context.push(
                        '/settings/manage-shares/share-amount-value',
                      ),
                icon: const Icon(Icons.edit_outlined),
                label: Text(context.l10n.adminShareAmountValueTitle),
              ),
              const SizedBox(height: 12),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Admin has full authority. Share changes are applied directly by admin.',
                  ),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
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
