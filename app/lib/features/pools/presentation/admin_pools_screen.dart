import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/network/connectivity_provider.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/offline_banner.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/pools/domain/pool_models.dart';
import 'package:maida_sacco/features/pools/presentation/pool_providers.dart';

class AdminPoolsScreen extends ConsumerStatefulWidget {
  const AdminPoolsScreen({super.key});

  @override
  ConsumerState<AdminPoolsScreen> createState() => _AdminPoolsScreenState();
}

class _AdminPoolsScreenState extends ConsumerState<AdminPoolsScreen> {
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null ||
        !(profile.canTreasurer ||
            profile.canBoardChair ||
            profile.canControlCommittee ||
            profile.canSecretary)) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.liquidityPools)),
        body: Center(child: Text(context.l10n.accessDenied)),
      );
    }
    final overview = ref.watch(poolOverviewProvider);
    final policies = ref.watch(poolPoliciesProvider);
    final problems = ref.watch(poolBalanceProblemsProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.liquidityPools),
          bottom: TabBar(
            tabs: [
              Tab(text: context.l10n.overview),
              Tab(text: context.l10n.policies),
              Tab(text: context.l10n.balanceCheck),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              const OfflineBanner(),
              if (_error != null)
                MaterialBanner(
                  content: Text(_error!),
                  actions: [
                    TextButton(
                      onPressed: () => setState(() => _error = null),
                      child: Text(context.l10n.done),
                    ),
                  ],
                ),
              Expanded(
                child: TabBarView(
                  children: [
                    _OverviewTab(
                      overview: overview,
                      busy: _busy,
                      canMove: profile.canTreasurer,
                      onRefresh: _refresh,
                      onAllocate: _allocate,
                      onTransfer: _transfer,
                      onDisburse: _disburse,
                    ),
                    _PoliciesTab(
                      overview: overview.valueOrNull,
                      policies: policies,
                      busy: _busy,
                      canPropose: profile.canTreasurer || profile.canBoardChair,
                      canDecide: profile.canBoardChair,
                      onRefresh: _refresh,
                      onPropose: _propose,
                      onDecide: _decide,
                    ),
                    _BalancesTab(problems: problems, onRefresh: _refresh),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(poolOverviewProvider)
      ..invalidate(poolPoliciesProvider)
      ..invalidate(poolBalanceProblemsProvider);
  }

  Future<void> _allocate(PoolOverview overview) async {
    final result = await showDialog<_MovementResult>(
      context: context,
      builder: (context) => _MovementDialog(
        title: context.l10n.allocateToPool,
        pools: overview.pools,
        requireDestination: false,
      ),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(poolRepositoryProvider)
          .allocate(
            poolCode: result.fromCode,
            amount: result.amount,
            memo: result.memo,
            idempotencyKey: Idempotency.next(),
          );
      await _refresh();
      if (mounted) _snack(context.l10n.poolAllocated);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _transfer(PoolOverview overview) async {
    final result = await showDialog<_MovementResult>(
      context: context,
      builder: (context) => _MovementDialog(
        title: context.l10n.transferBetweenPools,
        pools: overview.pools,
        requireDestination: true,
      ),
    );
    if (result == null || result.toCode == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(poolRepositoryProvider)
          .transfer(
            fromCode: result.fromCode,
            toCode: result.toCode!,
            amount: result.amount,
            memo: result.memo,
            idempotencyKey: Idempotency.next(),
          );
      await _refresh();
      if (mounted) _snack(context.l10n.poolTransferred);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disburse(PoolOverview overview) async {
    final result = await showDialog<_MovementResult>(
      context: context,
      builder: (context) => _MovementDialog(
        title: context.l10n.disburse,
        pools: overview.pools,
        requireDestination: false,
        requireMemo: true,
      ),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busy = true);
    try {
      final check = await ref
          .read(poolRepositoryProvider)
          .canDisburse(poolCode: result.fromCode, amount: result.amount);
      if (!check.ok) {
        setState(() => _error = check.reason ?? context.l10n.validationError);
        return;
      }
      await ref
          .read(poolRepositoryProvider)
          .disburse(
            poolCode: result.fromCode,
            amount: result.amount,
            memo: result.memo,
            idempotencyKey: Idempotency.next(),
          );
      await _refresh();
      if (mounted) _snack(context.l10n.disbursementRequested);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _propose(PoolOverview overview) async {
    final result = await showDialog<_PolicyFormResult>(
      context: context,
      builder: (context) => _PolicyFormDialog(pools: overview.pools),
    );
    if (result == null) return;
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = context.l10n.cannotWriteOffline);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(poolRepositoryProvider)
          .proposePolicy(
            allocations: result.allocations,
            minReservePct: result.minReservePct,
            note: result.note,
          );
      await _refresh();
      if (mounted) _snack(context.l10n.policyProposed);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decide(PoolPolicy policy, String decision) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          decision == 'approve'
              ? context.l10n.approvePolicy
              : context.l10n.rejectPolicy,
        ),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(labelText: context.l10n.noteHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(poolRepositoryProvider)
          .decidePolicy(
            version: policy.version,
            decision: decision,
            note: note.isEmpty ? null : note,
          );
      await _refresh();
      if (mounted) _snack(context.l10n.policyDecided);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = failureMessage(context, FailureMapper.from(error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.overview,
    required this.busy,
    required this.canMove,
    required this.onRefresh,
    required this.onAllocate,
    required this.onTransfer,
    required this.onDisburse,
  });

  final AsyncValue<PoolOverview> overview;
  final bool busy;
  final bool canMove;
  final Future<void> Function() onRefresh;
  final Future<void> Function(PoolOverview) onAllocate;
  final Future<void> Function(PoolOverview) onTransfer;
  final Future<void> Function(PoolOverview) onDisburse;

  @override
  Widget build(BuildContext context) {
    return overview.when(
      data: (data) => RefreshIndicator(
        onRefresh: onRefresh,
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
                      context.l10n.pooledCash,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      Money.formatEtb(data.pooledCash),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _MoneyRow(
                      label: context.l10n.allocated,
                      value: data.allocated,
                    ),
                    _MoneyRow(
                      label: context.l10n.unallocated,
                      value: data.unallocated,
                    ),
                    if (data.policyVersion != null)
                      _MoneyRow(
                        label: context.l10n.policyVersion,
                        value: '${data.policyVersion}',
                      ),
                    if (data.reserveOk != null)
                      Row(
                        children: [
                          Icon(
                            data.reserveOk!
                                ? Icons.check_circle_outline
                                : Icons.error_outline,
                            color: data.reserveOk!
                                ? AppColors.navy
                                : AppColors.alert,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            data.reserveOk!
                                ? context.l10n.reserveHealthy
                                : context.l10n.reserveBreached,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canMove) ...[
                  FilledButton.icon(
                    onPressed: busy ? null : () => onAllocate(data),
                    icon: const Icon(Icons.call_split),
                    label: Text(context.l10n.allocateToPool),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => onTransfer(data),
                    icon: const Icon(Icons.swap_horiz),
                    label: Text(context.l10n.transferBetweenPools),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => onDisburse(data),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(context.l10n.disburse),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: busy ? null : onRefresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.refresh),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.poolBalances,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final pool in data.pools)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              pool.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            Money.formatEtb(pool.balance),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${pool.actualPct.toStringAsFixed(1)}% / ${pool.targetPct.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: _progress(pool),
                        borderRadius: BorderRadius.circular(4),
                        minHeight: 8,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(error: error, onRetry: onRefresh),
    );
  }

  static double _progress(LiquidityPool pool) {
    if (pool.maxPct <= 0) return 0;
    return (pool.actualPct / pool.maxPct).clamp(0, 1).toDouble();
  }
}

class _PoliciesTab extends StatelessWidget {
  const _PoliciesTab({
    required this.overview,
    required this.policies,
    required this.busy,
    required this.canPropose,
    required this.canDecide,
    required this.onRefresh,
    required this.onPropose,
    required this.onDecide,
  });

  final PoolOverview? overview;
  final AsyncValue<List<PoolPolicy>> policies;
  final bool busy;
  final bool canPropose;
  final bool canDecide;
  final Future<void> Function() onRefresh;
  final Future<void> Function(PoolOverview) onPropose;
  final Future<void> Function(PoolPolicy, String) onDecide;

  @override
  Widget build(BuildContext context) {
    return policies.when(
      data: (items) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (canPropose && overview != null && overview!.pools.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: busy ? null : () => onPropose(overview!),
                  icon: const Icon(Icons.add_chart),
                  label: Text(context.l10n.proposePolicy),
                ),
              ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Column(
                children: [
                  const SizedBox(height: 40),
                  const Icon(Icons.policy_outlined, size: 56),
                  const SizedBox(height: 12),
                  Text(context.l10n.noPolicies, textAlign: TextAlign.center),
                ],
              )
            else
              for (final policy in items)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ExpansionTile(
                    title: Text(
                      '${context.l10n.policyVersion} ${policy.version}',
                    ),
                    subtitle: Text(
                      '${poolPolicyStatusLabel(context, policy.status)} · ${context.l10n.minReserve}: ${policy.minReservePct.toStringAsFixed(1)}%',
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in policy.allocations.entries)
                        _MoneyRow(
                          label: entry.key,
                          value: '${entry.value.toStringAsFixed(2)}%',
                          raw: true,
                        ),
                      if (policy.note != null) ...[
                        const SizedBox(height: 8),
                        Text(policy.note!),
                      ],
                      if (policy.decisionNote != null) ...[
                        const SizedBox(height: 8),
                        Text(policy.decisionNote!),
                      ],
                      if (policy.createdAt != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          AddisTime.format(policy.createdAt!),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (canDecide && policy.isPending) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () => onDecide(policy, 'approve'),
                              child: Text(context.l10n.approve),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => onDecide(policy, 'reject'),
                              child: Text(context.l10n.reject),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(error: error, onRetry: onRefresh),
    );
  }
}

class _BalancesTab extends ConsumerWidget {
  const _BalancesTab({required this.problems, required this.onRefresh});

  final AsyncValue<List<PoolBalanceProblem>> problems;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return problems.when(
      data: (items) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: items.isEmpty ? null : const Color(0xFFFFF1F0),
              child: ListTile(
                leading: Icon(
                  items.isEmpty ? Icons.check_circle : Icons.error,
                  color: items.isEmpty ? AppColors.navy : AppColors.alert,
                ),
                title: Text(
                  items.isEmpty
                      ? context.l10n.allChecksPass
                      : context.l10n.failedChecks,
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final item in items)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.warning_amber_outlined,
                    color: AppColors.alert,
                  ),
                  title: Text(item.problem),
                  subtitle: item.detail == null ? null : Text(item.detail!),
                ),
              ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.refresh),
                ),
              ),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(error: error, onRetry: onRefresh),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({required this.label, required this.value, this.raw = false});

  final String label;
  final String value;
  final bool raw;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(raw ? value : Money.formatEtb(value)),
        ],
      ),
    );
  }
}

String poolPolicyStatusLabel(BuildContext context, String status) {
  return switch (status) {
    'active' => context.l10n.statusActive,
    'pending_approval' => context.l10n.statusPendingApproval,
    'rejected' => context.l10n.rejectedStatus,
    'superseded' => context.l10n.statusSuperseded,
    _ => status,
  };
}

class _PolicyFormResult {
  const _PolicyFormResult({
    required this.allocations,
    required this.minReservePct,
    this.note,
  });

  final Map<String, double> allocations;
  final double minReservePct;
  final String? note;
}

class _PolicyFormDialog extends StatefulWidget {
  const _PolicyFormDialog({required this.pools});

  final List<LiquidityPool> pools;

  @override
  State<_PolicyFormDialog> createState() => _PolicyFormDialogState();
}

class _PolicyFormDialogState extends State<_PolicyFormDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final pool in widget.pools)
      pool.code: TextEditingController(text: pool.targetPct.toStringAsFixed(2)),
  };
  final _reserve = TextEditingController(text: '20');
  final _note = TextEditingController();

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _reserve.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.proposePolicy),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final pool in widget.pools) ...[
                TextField(
                  controller: _controllers[pool.code],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
                  ],
                  decoration: InputDecoration(
                    labelText: '${pool.name} (%)',
                    helperText: context.l10n.allowedRange(
                      pool.minPct.toStringAsFixed(1),
                      pool.maxPct.toStringAsFixed(1),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: _reserve,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.l10n.minReservePct,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                decoration: InputDecoration(labelText: context.l10n.noteHint),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            final allocations = <String, double>{};
            for (final entry in _controllers.entries) {
              allocations[entry.key] =
                  double.tryParse(entry.value.text.trim()) ?? 0;
            }
            final sum = allocations.values.fold<double>(0, (a, b) => a + b);
            final reserve = double.tryParse(_reserve.text.trim()) ?? -1;
            if (sum.roundToDouble() != 100 || reserve < 0 || reserve > 100) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.validationError)),
              );
              return;
            }
            Navigator.of(context).pop(
              _PolicyFormResult(
                allocations: allocations,
                minReservePct: reserve,
                note: _note.text.trim().isEmpty ? null : _note.text.trim(),
              ),
            );
          },
          child: Text(context.l10n.submit),
        ),
      ],
    );
  }
}

class _MovementResult {
  const _MovementResult({
    required this.fromCode,
    required this.amount,
    required this.memo,
    this.toCode,
  });

  final String fromCode;
  final String? toCode;
  final String amount;
  final String memo;
}

class _MovementDialog extends StatefulWidget {
  const _MovementDialog({
    required this.title,
    required this.pools,
    required this.requireDestination,
    this.requireMemo = false,
  });

  final String title;
  final List<LiquidityPool> pools;
  final bool requireDestination;
  final bool requireMemo;

  @override
  State<_MovementDialog> createState() => _MovementDialogState();
}

class _MovementDialogState extends State<_MovementDialog> {
  String? _from;
  String? _to;
  final _amount = TextEditingController();
  final _memo = TextEditingController();

  @override
  void initState() {
    super.initState();
    _from = widget.pools.isEmpty ? null : widget.pools.first.code;
    if (widget.requireDestination && widget.pools.length > 1) {
      _to = widget.pools[1].code;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _memo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _from,
              decoration: InputDecoration(
                labelText: widget.requireDestination
                    ? context.l10n.fromPool
                    : context.l10n.pool,
              ),
              items: [
                for (final pool in widget.pools)
                  DropdownMenuItem(value: pool.code, child: Text(pool.name)),
              ],
              onChanged: (value) => setState(() => _from = value),
            ),
            if (widget.requireDestination) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _to,
                decoration: InputDecoration(labelText: context.l10n.toPool),
                items: [
                  for (final pool in widget.pools)
                    if (pool.code != _from)
                      DropdownMenuItem(
                        value: pool.code,
                        child: Text(pool.name),
                      ),
                ],
                onChanged: (value) => setState(() => _to = value),
              ),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: context.l10n.amount,
                hintText: '0.00',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _memo,
              decoration: InputDecoration(labelText: context.l10n.memo),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            final raw = _amount.text.trim();
            final parsed = double.tryParse(raw);
            if (widget.requireMemo && _memo.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.validationError)),
              );
              return;
            }
            if (_from == null ||
                parsed == null ||
                parsed <= 0 ||
                !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(raw) ||
                (widget.requireDestination && _to == null)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.invalidAmount)),
              );
              return;
            }
            Navigator.of(context).pop(
              _MovementResult(
                fromCode: _from!,
                toCode: _to,
                amount: parsed.toStringAsFixed(2),
                memo: _memo.text.trim(),
              ),
            );
          },
          child: Text(context.l10n.confirm),
        ),
      ],
    );
  }
}
