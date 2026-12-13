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
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/valuation/domain/valuation_models.dart';
import 'package:maida_sacco/features/valuation/presentation/valuation_providers.dart';

class AdminAnnualResultsScreen extends ConsumerStatefulWidget {
  const AdminAnnualResultsScreen({super.key});

  @override
  ConsumerState<AdminAnnualResultsScreen> createState() =>
      _AdminAnnualResultsScreenState();
}

class _AdminAnnualResultsScreenState
    extends ConsumerState<AdminAnnualResultsScreen> {
  String? _busyId;

  bool _canRead(MemberProfile profile) =>
      profile.canTreasurer ||
      profile.canBoardChair ||
      profile.canControlCommittee;

  bool _canRecord(MemberProfile profile) => profile.canTreasurer;

  bool _canApprove(MemberProfile profile, AnnualResult result) =>
      (profile.canBoardChair || profile.canControlCommittee) &&
      result.isPending &&
      result.createdBy != profile.id;

  Future<void> _openRecordForm() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const _AnnualResultsForm(),
    );
    if (saved == true && mounted) {
      ref.invalidate(annualResultsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.annualResultsSubmitted)),
      );
    }
  }

  Future<void> _approve(AnnualResult result) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.approveAnnualResultsConfirm),
        content: Text(context.l10n.approveAnnualResultsBody(result.fiscalYear)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.approve),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyId = result.id);
    try {
      await ref
          .read(valuationRepositoryProvider)
          .approveAnnualResults(result.id);
      ref
        ..invalidate(annualResultsProvider)
        ..invalidate(valuationMetricsProvider)
        ..invalidate(shareStateControllerProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.annualResultsApproved)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(context, FailureMapper.from(error))),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final offline = ref.watch(isOfflineProvider);
    if (profile == null || !_canRead(profile)) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.annualResults)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(context.l10n.accessDenied, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    final results = ref.watch(annualResultsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.annualResults),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: () => ref.invalidate(annualResultsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _canRecord(profile) && !offline
          ? FloatingActionButton.extended(
              onPressed: _openRecordForm,
              icon: const Icon(Icons.add),
              label: Text(context.l10n.recordAnnualResults),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: results.when(
                data: (items) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(annualResultsProvider);
                    await ref.read(annualResultsProvider.future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    children: [
                      _introCard(context),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        _emptyCard(context)
                      else
                        for (final item in items) ...[
                          _ResultCard(
                            result: item,
                            canApprove: _canApprove(profile, item),
                            isBusy: _busyId == item.id,
                            isCreator: item.createdBy == profile.id,
                            onApprove: () => _approve(item),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(annualResultsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _introCard(BuildContext context) {
    return Card(
      color: AppColors.navy,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(
              Icons.verified_outlined,
              color: AppColors.gold,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.annualResults,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.annualResultsSubtitle,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 42, color: AppColors.slate),
            const SizedBox(height: 10),
            Text(
              context.l10n.annualResultsEmpty,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.annualResultsEmptyBody,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.canApprove,
    required this.isBusy,
    required this.isCreator,
    required this.onApprove,
  });

  final AnnualResult result;
  final bool canApprove;
  final bool isBusy;
  final bool isCreator;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${context.l10n.fiscalYear} ${result.fiscalYear}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                _StatusChip(status: result.status),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${context.l10n.fiscalYearEnd}: ${result.fiscalYearEndDate}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Text(
              '${context.l10n.auditReportRef}: ${result.auditReportRef}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.slate),
            ),
            const Divider(height: 24),
            _amountRow(
              context,
              context.l10n.auditedNetProfit,
              Money.formatEtb(result.auditedNetProfit),
            ),
            _amountRow(
              context,
              context.l10n.auditedNetAssets,
              Money.formatDecimalEtb(result.netAssets),
            ),
            _amountRow(
              context,
              context.l10n.auditedVps,
              result.vps == null ? '—' : Money.formatEtb(result.vps!),
            ),
            _amountRow(
              context,
              context.l10n.auditedEps,
              result.eps == null ? '—' : Money.formatEtb(result.eps!),
            ),
            _amountRow(
              context,
              context.l10n.totalSharesAtYearEnd,
              '${result.totalSharesAtYearEnd}',
            ),
            _amountRow(
              context,
              context.l10n.soldSharesAtYearEnd,
              '${result.soldSharesAtYearEnd}',
            ),
            _amountRow(
              context,
              context.l10n.shareBasis,
              result.shareBasis == 'sold'
                  ? context.l10n.shareBasisSold
                  : context.l10n.shareBasisAuthorized,
            ),
            if (result.approvedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.annualResultApprovedOn(
                  AddisTime.format(result.approvedAt!),
                ),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.success),
              ),
            ],
            if (result.isPending) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.annualResultAwaitingApproval,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.darkGold),
              ),
              if (isCreator)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    context.l10n.cannotApproveOwnResult,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
            if (canApprove) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: isBusy ? null : onApprove,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(context.l10n.approveAnnualResults),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _amountRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'approved' => (
        context.l10n.annualResultStatusApproved,
        AppColors.success,
      ),
      'rejected' => (context.l10n.annualResultStatusRejected, AppColors.alert),
      'pending_approval' => (
        context.l10n.annualResultStatusPending,
        AppColors.darkGold,
      ),
      _ => (context.l10n.annualResultStatusDraft, AppColors.slate),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _AnnualResultsForm extends ConsumerStatefulWidget {
  const _AnnualResultsForm();

  @override
  ConsumerState<_AnnualResultsForm> createState() => _AnnualResultsFormState();
}

class _AnnualResultsFormState extends ConsumerState<_AnnualResultsForm> {
  final _formKey = GlobalKey<FormState>();
  final _year = TextEditingController();
  final _profit = TextEditingController();
  final _assets = TextEditingController();
  final _liabilities = TextEditingController();
  final _savings = TextEditingController();
  final _shares = TextEditingController();
  final _reference = TextEditingController();
  final _idempotencyKey = Idempotency.next();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _year.dispose();
    _profit.dispose();
    _assets.dispose();
    _liabilities.dispose();
    _savings.dispose();
    _shares.dispose();
    _reference.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return context.l10n.requiredField;
    }
    return null;
  }

  String? _money(String? value, {bool allowNegative = false}) {
    final required = _required(value);
    if (required != null) return required;
    final pattern = allowNegative
        ? RegExp(r'^-?\d+(\.\d{1,2})?$')
        : RegExp(r'^\d+(\.\d{1,2})?$');
    if (!pattern.hasMatch(value!.trim())) {
      return context.l10n.invalidNumber;
    }
    return null;
  }

  String? _wholeNumber(String? value) {
    final required = _required(value);
    if (required != null) return required;
    if (!RegExp(r'^\d+$').hasMatch(value!.trim())) {
      return context.l10n.invalidInteger;
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final assets = double.parse(_assets.text.trim());
    final liabilities = double.parse(_liabilities.text.trim());
    final savings = double.parse(_savings.text.trim());
    if (savings > liabilities) {
      setState(() => _error = context.l10n.savingsExceedLiabilities);
      return;
    }
    if (assets < 0 || liabilities < 0 || savings < 0) {
      setState(() => _error = context.l10n.mustBeNonNegative);
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(valuationRepositoryProvider)
          .recordAnnualResults(
            fiscalYear: int.parse(_year.text.trim()),
            auditedNetProfit: double.parse(
              _profit.text.trim(),
            ).toStringAsFixed(2),
            totalAssets: assets.toStringAsFixed(2),
            totalLiabilities: liabilities.toStringAsFixed(2),
            memberSavings: savings.toStringAsFixed(2),
            totalSharesAtYearEnd: int.parse(_shares.text.trim()),
            auditReportRef: _reference.text.trim(),
            idempotencyKey: _idempotencyKey,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = failureMessage(context, FailureMapper.from(error)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(isOfflineProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.recordAnnualResults,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.fiscalYearEndNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _year,
              decoration: InputDecoration(labelText: context.l10n.fiscalYear),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: _wholeNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _profit,
              decoration: InputDecoration(
                labelText: context.l10n.auditedNetProfit,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              validator: (value) => _money(value, allowNegative: true),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _assets,
              decoration: InputDecoration(labelText: context.l10n.totalAssets),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _money,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _liabilities,
              decoration: InputDecoration(
                labelText: context.l10n.totalLiabilities,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _money,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _savings,
              decoration: InputDecoration(
                labelText: context.l10n.memberSavings,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _money,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _shares,
              decoration: InputDecoration(
                labelText: context.l10n.totalSharesAtYearEnd,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: _wholeNumber,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reference,
              decoration: InputDecoration(
                labelText: context.l10n.auditReportRef,
                hintText: context.l10n.auditReportRefHint,
              ),
              textCapitalization: TextCapitalization.characters,
              maxLength: 500,
              validator: _required,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (offline) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.offlineBanner,
                style: const TextStyle(color: AppColors.darkGold),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy || offline ? null : _submit,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(context.l10n.submitAnnualResults),
            ),
          ],
        ),
      ),
    );
  }
}
