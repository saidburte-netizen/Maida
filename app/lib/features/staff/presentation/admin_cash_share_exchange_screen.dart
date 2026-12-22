import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/admin_cash_pooling_screen.dart'
    show cashLedgerProvider;
import 'package:maida_sacco/features/staff/presentation/admin_pending_requests_tab.dart';
import 'package:maida_sacco/features/staff/presentation/staff_providers.dart';

/// Admin-only "Cash & shares": cash in sells shares and cash out redeems
/// shares, both at the live share price. The old raw cash screen is a separate
/// income/expense adjustment screen and must not be used for member money.
class AdminCashShareExchangeScreen extends StatelessWidget {
  const AdminCashShareExchangeScreen({super.key, this.initialIndex = 0});

  /// Starting tab: 0 for cash in, 1 for cash out, 2 for pending member
  /// requests. Tests use this to open a tab without hit-testing the tab bar.
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cash & shares'),
          actions: const [_EditSharePriceAction(), _ClearTestCashAction()],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Add cash (sell shares)'),
              Tab(text: 'Withdraw cash (redeem shares)'),
              Tab(text: 'Pending member requests'),
            ],
          ),
        ),
        body: BrandedPageBackground(
          child: TabBarView(
            children: [
              const _ExchangeTab(issue: true),
              const _ExchangeTab(issue: false),
              const AdminPendingRequestsTab(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Edits the live share price with a required reason.
class _EditSharePriceAction extends ConsumerStatefulWidget {
  const _EditSharePriceAction();

  @override
  ConsumerState<_EditSharePriceAction> createState() =>
      _EditSharePriceActionState();
}

class _EditSharePriceActionState extends ConsumerState<_EditSharePriceAction> {
  bool _busy = false;
  String? _idempotencyKey;

  void _invalidate() {
    ref
      ..invalidate(shareStateControllerProvider)
      ..invalidate(shareHistoryProvider)
      ..invalidate(sharePricingProvider)
      ..invalidate(sharePriceHistoryProvider)
      ..invalidate(priceChangeProvider)
      ..invalidate(holdingsProvider)
      ..invalidate(cashLedgerProvider)
      ..invalidate(verifiedMembersProvider)
      ..invalidate(pendingRequestsProvider)
      ..invalidate(shareReportProvider);
  }

  Future<void> _edit() async {
    final currentPrice =
        ref
            .read(shareStateControllerProvider)
            .valueOrNull
            ?.state
            .currentShareValue ??
        ref.read(sharePricingProvider).valueOrNull?.computedPrice ??
        '0.00';
    final values = await showDialog<({String target, String reason})>(
      context: context,
      builder: (ctx) => _SharePriceEditDialog(currentPrice: currentPrice),
    );
    if (values == null || !mounted || _busy) return;

    _idempotencyKey ??= Idempotency.next();
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(staffRepositoryProvider)
          .adminSetSharePrice(
            targetPrice: values.target,
            reason: values.reason,
            idempotencyKey: _idempotencyKey!,
          );
      if (!mounted) return;
      _idempotencyKey = null;
      _invalidate();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Share price updated'),
          content: Text(
            'Previous price: ETB ${result.previousPrice}\n'
            'New price: ETB ${result.price}\n'
            'Method: ${result.method == 'offer_price' ? 'Offer price' : 'Net other assets adjustment'}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(exchangeErrorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('edit-share-price'),
      onPressed: _busy ? null : _edit,
      icon: const Icon(Icons.price_change_outlined),
      tooltip: 'Edit share price',
    );
  }
}

class _SharePriceEditDialog extends StatefulWidget {
  const _SharePriceEditDialog({required this.currentPrice});

  final String currentPrice;

  @override
  State<_SharePriceEditDialog> createState() => _SharePriceEditDialogState();
}

class _SharePriceEditDialogState extends State<_SharePriceEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _target = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _target.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, (
      target: _target.text.trim(),
      reason: _reason.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit share price'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current price: ETB ${widget.currentPrice}'),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('price-edit-target'),
                controller: _target,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Target price (ETB)',
                ),
                validator: (value) {
                  final parsed = double.tryParse((value ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a positive price.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('price-edit-reason'),
                controller: _reason,
                decoration: const InputDecoration(labelText: 'Reason'),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Reason is required.' : null,
              ),
              const SizedBox(height: 14),
              Text(
                'With shares sold, this adjusts net other assets so price = '
                '(pooled cash + net other assets) / shares sold.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('price-edit-submit'),
          onPressed: _submit,
          child: const Text('Update price'),
        ),
      ],
    );
  }
}

/// Clears test cash only while no shares have been sold. Once shares are sold,
/// pooled cash belongs to members and cannot be removed as an adjustment.
class _ClearTestCashAction extends ConsumerStatefulWidget {
  const _ClearTestCashAction();

  @override
  ConsumerState<_ClearTestCashAction> createState() =>
      _ClearTestCashActionState();
}

class _ClearTestCashActionState extends ConsumerState<_ClearTestCashAction> {
  bool _busy = false;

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

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear test cash'),
        content: const Text(
          'Remove pooled cash recorded before any shares were sold. '
          'This writes a cash-out adjustment.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final result = await ref
          .read(staffRepositoryProvider)
          .adminClearUnbackedCash(
            memo: 'Clear test cash with no shares sold',
            idempotencyKey: Idempotency.next(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Cleared ETB ${result.cleared}.')));
      _invalidate();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(exchangeErrorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final share = ref.watch(shareStateControllerProvider).valueOrNull;
    final canClear =
        share != null &&
        share.state.soldShares == 0 &&
        Money.parse(share.state.pooledCash) > Money.parse('0.00');
    if (!canClear) return const SizedBox.shrink();
    return IconButton(
      key: const Key('clear-test-cash'),
      onPressed: _busy ? null : _clear,
      icon: const Icon(Icons.cleaning_services_outlined),
      tooltip: 'Clear test cash',
    );
  }
}

String exchangeErrorText(Object error) {
  final raw = error is PostgrestException ? error.message : error.toString();
  final text = raw.toLowerCase();
  if (text.contains('not_verified')) {
    return 'Choose a verified member.';
  }
  if (text.contains('insufficient_remaining_shares')) {
    return 'Not enough shares remain authorized. Choose fewer shares.';
  }
  if (text.contains('insufficient_cash')) {
    if (text.contains('cash received')) {
      return 'Cash received is less than the amount due.';
    }
    return 'Not enough pooled cash for this redemption. Choose fewer shares.';
  }
  if (text.contains('exceeds amount due')) {
    return 'Cash received must match the amount due.';
  }
  if (text.contains('cash received must be positive')) {
    return 'Enter a positive cash amount.';
  }
  if (text.contains('shares are already sold')) {
    return 'Cash cannot be cleared after shares have been sold.';
  }
  if (text.contains('no pooled cash to clear')) {
    return 'There is no pooled cash to clear.';
  }
  final holds = RegExp(
    r'member holds (\d+) shares but (\d+) requested',
    caseSensitive: false,
  ).firstMatch(raw);
  if (holds != null) {
    return 'The member holds only ${holds.group(1)} shares. Choose fewer shares.';
  }
  if (text.contains('clear it first') ||
      (text.contains('pooled cash') && text.contains('no shares sold'))) {
    return 'Clear pooled cash before issuing shares when no shares have been '
        'sold.';
  }
  if (text.contains('payment reference')) {
    return 'Enter a payment reference.';
  }
  if (text.contains('shares must be positive')) {
    return 'Enter a positive share count.';
  }
  final validation = RegExp(
    r'validation_failed:\s*([^"}]+)',
    caseSensitive: false,
  ).firstMatch(raw);
  if (validation != null) {
    final message = validation
        .group(1)!
        .trim()
        .replaceAll(RegExp(r'[,)]+$'), '')
        .trim();
    return message.isEmpty ? 'Check the form and try again.' : message;
  }
  return 'Could not complete the exchange: $raw';
}

class _ExchangeTab extends ConsumerStatefulWidget {
  const _ExchangeTab({required this.issue});

  final bool issue;

  @override
  ConsumerState<_ExchangeTab> createState() => _ExchangeTabState();
}

class _ExchangeTabState extends ConsumerState<_ExchangeTab> {
  final _amountController = TextEditingController();
  final _sharesController = TextEditingController();
  final _searchController = TextEditingController();
  final _paymentRefController = TextEditingController();
  Timer? _debounce;

  bool _byAmount = true;
  VerifiedMember? _member;
  ExchangeQuote? _quote;
  String? _error;
  ExchangeResult? _success;
  String? _idempotencyKey;
  bool _busy = false;
  String _search = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _amountController.dispose();
    _sharesController.dispose();
    _searchController.dispose();
    _paymentRefController.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    _debounce?.cancel();
    _success = null;
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 350), _fetchQuote);
  }

  Future<void> _fetchQuote() async {
    final amountText = _amountController.text.trim();
    final sharesText = _sharesController.text.trim();
    final amount = _byAmount ? double.tryParse(amountText) : null;
    final shares = _byAmount ? null : int.tryParse(sharesText);
    if ((amount == null || amount <= 0) && (shares == null || shares <= 0)) {
      if (mounted) setState(() => _quote = null);
      return;
    }
    try {
      final quote = await ref
          .read(staffRepositoryProvider)
          .adminQuoteExchange(
            amount: amount != null && amount > 0
                ? amount.toStringAsFixed(2)
                : null,
            shares: shares != null && shares > 0 ? shares : null,
          );
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _quote = null;
        _error = exchangeErrorText(e);
      });
    }
  }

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

  Future<void> _submit() async {
    final member = _member;
    final quote = _quote;
    final paymentRef = _paymentRefController.text.trim();
    if (member == null || quote == null || paymentRef.isEmpty || _busy) {
      setState(() {
        _error = member == null
            ? 'Choose a member.'
            : quote == null
            ? 'Enter an amount or share count to get a live quote.'
            : 'Enter a payment reference.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm exchange'),
        content: Text(
          '${widget.issue ? 'Add cash (sell shares)' : 'Withdraw cash (redeem shares)'}\n'
          'Member: ${member.fullName} (${member.memberNo})\n'
          'Shares: ${quote.shares}\n'
          'Price per share: ETB ${quote.pricePerShare}\n'
          'Amount: ETB ${quote.amount}\n'
          'Remainder: ETB ${quote.remainder}\n'
          'Payment reference: $paymentRef\n\n'
          'This uses the live share price shown above.',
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

    // One key per attempt; reuse it on retry so the server can deduplicate.
    _idempotencyKey ??= Idempotency.next();
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });
    try {
      final repo = ref.read(staffRepositoryProvider);
      final result = widget.issue
          ? await repo.adminIssueShares(
              memberId: member.id,
              shares: quote.shares,
              paymentRef: paymentRef,
              idempotencyKey: _idempotencyKey!,
            )
          : await repo.adminRedeemShares(
              memberId: member.id,
              shares: quote.shares,
              paymentRef: paymentRef,
              idempotencyKey: _idempotencyKey!,
            );
      if (!mounted) return;
      setState(() {
        _success = result;
        _idempotencyKey = null;
        _paymentRefController.clear();
      });
      _invalidate();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = exchangeErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(verifiedMembersProvider);
    final filtered =
        members.valueOrNull?.where((m) => m.matches(_search)).toList() ??
        const <VerifiedMember>[];
    final items = <VerifiedMember>[
      if (_member != null && !_member!.matches(_search)) _member!,
      ...filtered,
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.issue
              ? 'Cash in: sell shares to a verified member at the live price.'
              : 'Cash out: redeem a member’s shares at the live price.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('exchange-search'),
          controller: _searchController,
          decoration: const InputDecoration(
            labelText: 'Search verified members (name or number)',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) => setState(() => _search = value),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<VerifiedMember>(
          key: const Key('exchange-member'),
          value: _member,
          decoration: const InputDecoration(labelText: 'Verified member'),
          items: [
            const DropdownMenuItem<VerifiedMember>(
              value: null,
              child: Text('Select a member'),
            ),
            ...items.map(
              (m) => DropdownMenuItem<VerifiedMember>(
                value: m,
                child: Text(
                  widget.issue
                      ? '${m.fullName} (${m.memberNo})'
                      : '${m.fullName} (${m.memberNo}) — ${m.shares} shares',
                ),
              ),
            ),
          ],
          onChanged: (value) => setState(() {
            _member = value;
            _success = null;
          }),
        ),
        if (!widget.issue && _member != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Member currently holds ${_member!.shares} shares.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (members.hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              exchangeErrorText(members.error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (members.isLoading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(),
          ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('By amount')),
            ButtonSegment(value: false, label: Text('By shares')),
          ],
          selected: {_byAmount},
          onSelectionChanged: (selection) => setState(() {
            _byAmount = selection.first;
            _quote = null;
            _success = null;
          }),
        ),
        const SizedBox(height: 12),
        if (_byAmount)
          TextField(
            key: const Key('exchange-amount'),
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount (ETB)',
              helperText: 'Rounded down to whole shares',
            ),
            onChanged: (_) => _onInputChanged(),
          )
        else
          TextField(
            key: const Key('exchange-shares'),
            controller: _sharesController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Shares'),
            onChanged: (_) => _onInputChanged(),
          ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('exchange-payment-ref'),
          controller: _paymentRefController,
          decoration: const InputDecoration(labelText: 'Payment reference'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live quote',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (_quote == null)
                  const Text(
                    'Enter an amount or share count to see the live quote.',
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row('Price per share', 'ETB ${_quote!.pricePerShare}'),
                      _row('Shares', '${_quote!.shares}'),
                      _row('Amount', 'ETB ${_quote!.amount}'),
                      _row('Remainder', 'ETB ${_quote!.remainder}'),
                      _row('Pooled cash', 'ETB ${_quote!.pooledCash}'),
                      _row('Remaining shares', '${_quote!.remainingShares}'),
                    ],
                  ),
              ],
            ),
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
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${widget.issue ? 'Issued' : 'Redeemed'} '
                '${_success!.shares} shares for ETB ${_success!.amount}.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('exchange-submit'),
          onPressed: _busy ? null : _submit,
          icon: const Icon(Icons.swap_horiz),
          label: Text(
            _busy
                ? 'Working…'
                : widget.issue
                ? 'Add cash (sell shares)'
                : 'Withdraw cash (redeem shares)',
          ),
        ),
        const SizedBox(height: 80),
      ],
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
