import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/live_price_badge.dart';
import 'package:maida_sacco/features/share_state/presentation/widgets/price_change_indicator.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

final cashLedgerProvider = FutureProvider.autoDispose((ref) {
  ref.watch(sharePriceEventsProvider);
  return ref.watch(staffRepositoryProvider).listCashLedger(limit: 50);
});

class AdminCashPoolingScreen extends ConsumerStatefulWidget {
  const AdminCashPoolingScreen({super.key});
  @override
  ConsumerState<AdminCashPoolingScreen> createState() => _State();
}

class _State extends ConsumerState<AdminCashPoolingScreen> {
  bool _busy = false;

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  void _err(Object e) => _msg(failureMessage(context, FailureMapper.from(e)));

  void _refreshPrice() {
    ref
      ..invalidate(cashLedgerProvider)
      ..invalidate(sharePricingProvider)
      ..invalidate(sharePriceHistoryProvider)
      ..invalidate(priceChangeProvider)
      ..invalidate(shareStateControllerProvider)
      ..invalidate(holdingsProvider)
      ..invalidate(shareReportProvider);
  }

  Future<void> _addCash() async {
    final amount = TextEditingController();
    final memo = TextEditingController();
    String category = 'deposit';
    String direction = 'in';
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add adjustment'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items:
                      const [
                            'deposit',
                            'income',
                            'adjustment',
                            'withdrawal',
                            'expense',
                          ]
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                  onChanged: (v) => setS(() {
                    category = v ?? 'deposit';
                    direction =
                        (category == 'withdrawal' || category == 'expense')
                        ? 'out'
                        : 'in';
                  }),
                ),
                TextFormField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Amount (ETB)'),
                  validator: (v) =>
                      ((double.tryParse(v?.trim() ?? '') ?? 0) > 0)
                      ? null
                      : 'Enter a positive amount',
                ),
                TextFormField(
                  controller: memo,
                  decoration: const InputDecoration(labelText: 'Memo'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Direction: $direction',
                  style: Theme.of(ctx).textTheme.bodySmall,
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
      ),
    );
    if (ok != true || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm adjustment'),
        content: Text(
          '$category ($direction) ETB ${amount.text.trim()}?\n${memo.text.trim()}',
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
          .postCashEntry(
            category: category,
            direction: direction,
            amount: double.parse(amount.text.trim()).toStringAsFixed(2),
            memo: memo.text.trim().isEmpty ? category : memo.text.trim(),
            idempotencyKey: Idempotency.next(),
          );
      _refreshPrice();
      if (mounted) _msg('Cash entry recorded. Dashboard price will refresh.');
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
    final ledger = ref.watch(cashLedgerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Income / expense adjustment')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _addCash,
        icon: const Icon(Icons.add),
        label: const Text('Add adjustment'),
      ),
      body: BrandedPageBackground(
        child: RefreshIndicator(
          onRefresh: () async => _refreshPrice(),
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
                        'This changes the share price.',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Do not use this screen for member money. Use '
                        'Cash & shares for member cash in and cash out.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
                                'Pooled cash',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            LivePriceBadge(live: p.liveMode),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _row('Pooled cash', Money.formatEtb(p.pooledCash)),
                        _row(
                          'Other net assets',
                          Money.formatEtb(p.netOtherAssets),
                        ),
                        _row('Shares sold', '${p.soldShares}'),
                        _row(
                          'Current share price',
                          Money.formatEtb(p.computedPrice),
                        ),
                        if (change != null) ...[
                          const SizedBox(height: 6),
                          PriceChangeIndicator(change: change),
                        ],
                        _row('Last updated', p.asOf.toLocal().toString()),
                      ],
                    ),
                  ),
                ),
                loading: () => const LinearProgressIndicator(),
                error: (e, _) =>
                    Text(failureMessage(context, FailureMapper.from(e))),
              ),
              const SizedBox(height: 12),
              Text(
                'Cash ledger',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ledger.when(
                data: (items) => items.isEmpty
                    ? const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No cash entries yet.'),
                        ),
                      )
                    : Column(
                        children: items
                            .map(
                              (e) => Card(
                                child: ListTile(
                                  title: Text(
                                    '${e.category} (${e.direction}) — ${Money.formatEtb(e.amount)}',
                                  ),
                                  subtitle: Text(
                                    '${e.memo ?? ''}\n${e.createdAt?.toLocal() ?? ''}',
                                  ),
                                  isThreeLine: true,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(failureMessage(context, FailureMapper.from(e))),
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
