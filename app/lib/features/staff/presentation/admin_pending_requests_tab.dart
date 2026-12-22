import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_pooling_screen.dart'
    show cashLedgerProvider;
import 'package:maida_sacco/features/staff/presentation/admin_cash_share_exchange_screen.dart'
    show exchangeErrorText;
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

/// Admin-only review of member purchase requests. The final price and amount
/// are recalculated by the server at confirmation time, so the live price is
/// shown next to the amount the admin must collect.
class AdminPendingRequestsTab extends ConsumerStatefulWidget {
  const AdminPendingRequestsTab({super.key});

  @override
  ConsumerState<AdminPendingRequestsTab> createState() => _State();
}

class _State extends ConsumerState<AdminPendingRequestsTab> {
  final Map<String, TextEditingController> _cashControllers = {};
  final Map<String, TextEditingController> _refControllers = {};
  final Map<String, String> _keys = {};
  final Set<String> _busy = {};
  String? _error;
  String? _success;

  @override
  void dispose() {
    for (final controller in _cashControllers.values) {
      controller.dispose();
    }
    for (final controller in _refControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _cashController(String id, String amountDue) =>
      _cashControllers.putIfAbsent(
        id,
        () => TextEditingController(text: amountDue),
      );

  TextEditingController _refController(String id, String? paymentRef) =>
      _refControllers.putIfAbsent(
        id,
        () => TextEditingController(text: paymentRef ?? ''),
      );

  void _invalidate() {
    ref
      ..invalidate(shareStateControllerProvider)
      ..invalidate(sharePricingProvider)
      ..invalidate(sharePriceHistoryProvider)
      ..invalidate(priceChangeProvider)
      ..invalidate(holdingsProvider)
      ..invalidate(cashLedgerProvider)
      ..invalidate(verifiedMembersProvider)
      ..invalidate(pendingRequestsProvider)
      ..invalidate(shareReportProvider);
  }

  Future<void> _confirm(
    PendingPurchaseRequest request,
    String amountDue,
  ) async {
    final cash = _cashController(request.id, amountDue).text.trim();
    final paymentRef = _refController(
      request.id,
      request.paymentRef,
    ).text.trim();
    if (cash.isEmpty || paymentRef.isEmpty) {
      setState(() {
        _error = cash.isEmpty
            ? 'Enter the cash received.'
            : 'Enter a payment reference.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm share purchase'),
        content: Text(
          'Member: ${request.fullName ?? ''} (${request.memberNo ?? ''})\n'
          'Shares: ${request.shares}\n'
          'Amount due: $amountDue\n'
          'Cash received: ETB $cash\n'
          'Payment reference: $paymentRef\n\n'
          'Shares are issued at the live price shown above.',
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

    _keys.putIfAbsent(request.id, Idempotency.next);
    setState(() {
      _busy.add(request.id);
      _error = null;
      _success = null;
    });
    try {
      await ref
          .read(staffRepositoryProvider)
          .confirmPurchase(
            requestId: request.id,
            cashReceived: cash,
            paymentRef: paymentRef,
            idempotencyKey: _keys[request.id]!,
          );
      if (!mounted) return;
      setState(() {
        _success = 'Confirmed ${request.shares} shares for $amountDue.';
        _keys.remove(request.id);
      });
      _invalidate();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = exchangeErrorText(e));
    } finally {
      if (mounted) setState(() => _busy.remove(request.id));
    }
  }

  Future<void> _reject(PendingPurchaseRequest request) async {
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject share request'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: reason,
            decoration: const InputDecoration(labelText: 'Reason'),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Enter a reason'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _busy.add(request.id);
      _error = null;
      _success = null;
    });
    try {
      await ref
          .read(staffRepositoryProvider)
          .rejectPurchase(requestId: request.id, reason: reason.text.trim());
      if (!mounted) return;
      setState(
        () => _success = 'Rejected the request from ${request.fullName ?? ''}.',
      );
      _invalidate();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = exchangeErrorText(e));
    } finally {
      if (mounted) setState(() => _busy.remove(request.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingRequestsProvider);
    final pricing = ref.watch(sharePricingProvider).valueOrNull;
    final livePrice = pricing?.computedPrice ?? '0.00';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Member requests are confirmed at the live share price.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Live price: ${Money.formatEtb(livePrice)}',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        pending.when(
          data: (items) => items.isEmpty
              ? const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('No pending member requests.')),
                  ),
                )
              : Column(
                  children: [
                    for (final request in items)
                      _RequestCard(
                        request: request,
                        livePrice: livePrice,
                        cashController: _cashController(
                          request.id,
                          Money.toContractString(
                            Money.multiply(
                              Money.parse(livePrice),
                              request.shares,
                            ),
                          ),
                        ),
                        refController: _refController(
                          request.id,
                          request.paymentRef,
                        ),
                        busy: _busy.contains(request.id),
                        onConfirm: () => _confirm(
                          request,
                          Money.formatDecimalEtb(
                            Money.multiply(
                              Money.parse(livePrice),
                              request.shares,
                            ),
                          ),
                        ),
                        onReject: () => _reject(request),
                      ),
                  ],
                ),
          loading: () => const Center(child: LinearProgressIndicator()),
          error: (error, _) => Text(
            exchangeErrorText(error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_success != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _success!,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.livePrice,
    required this.cashController,
    required this.refController,
    required this.busy,
    required this.onConfirm,
    required this.onReject,
  });

  final PendingPurchaseRequest request;
  final String livePrice;
  final TextEditingController cashController;
  final TextEditingController refController;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final amountDue = Money.formatDecimalEtb(
      Money.multiply(Money.parse(livePrice), request.shares),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${request.fullName ?? ''} (${request.memberNo ?? ''})',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('${request.shares} shares requested'),
            const SizedBox(height: 6),
            _row('Live price', Money.formatEtb(livePrice)),
            _row('Amount due', amountDue),
            if (request.pricePerShare != null)
              _row('Price when requested', 'ETB ${request.pricePerShare}'),
            const SizedBox(height: 10),
            TextField(
              key: Key('pending-cash-${request.id}'),
              controller: cashController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Cash received (ETB)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: Key('pending-ref-${request.id}'),
              controller: refController,
              decoration: const InputDecoration(labelText: 'Payment reference'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: Key('pending-reject-${request.id}'),
                    onPressed: busy ? null : onReject,
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: Key('pending-confirm-${request.id}'),
                    onPressed: busy ? null : onConfirm,
                    child: const Text('Confirm'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
