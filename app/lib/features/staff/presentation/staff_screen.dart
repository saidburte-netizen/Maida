import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/my_shares/presentation/my_shares_providers.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_controller.dart';
import 'package:maida_sacco/features/share_state/presentation/share_state_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/staff_trade_inbox_tab.dart';
import 'package:maida_sacco/features/settings/domain/account_deletion_request.dart';
import 'package:maida_sacco/features/settings/presentation/account_deletion_providers.dart';
import 'package:maida_sacco/features/settings/presentation/account_deletion_status_text.dart';
import 'package:maida_sacco/features/staff/domain/staff_models.dart';
import 'package:maida_sacco/features/staff/presentation/kyc_submission_review_dialog.dart';
import 'staff_providers.dart';
import 'widgets/confirmation_sheet.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  final Set<String> _busy = <String>{};
  static const ({String? queue, String? status}) _allTaskFilter = (
    queue: null,
    status: null,
  );
  String? _taskQueue;
  String? _taskStatus;
  bool _taskInitialized = false;
  String _reviewerFilter = 'all';

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(
    String key,
    Future<void> Function() action, {
    required String success,
    VoidCallback? refresh,
  }) async {
    setState(() => _busy.add(key));
    try {
      await action();
      refresh?.call();
      ref
        ..invalidate(shareStateControllerProvider)
        ..invalidate(shareHistoryProvider)
        ..invalidate(sharePricingProvider)
        ..invalidate(sharePriceHistoryProvider)
        ..invalidate(priceChangeProvider)
        ..invalidate(holdingsProvider)
        ..invalidate(balanceCheckProvider)
        ..invalidate(auditLogProvider)
        ..invalidate(shareReportProvider);
      _showMessage(success);
    } catch (error) {
      if (mounted)
        _showMessage(failureMessage(context, FailureMapper.from(error)));
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  Future<void> _confirmPurchase(PendingPurchaseRequest request) async {
    final values = await _showFields(
      title: context.l10n.confirmPurchase,
      fields: [
        _FieldSpec(
          key: 'cash',
          label: context.l10n.cashReceived,
          hint: context.l10n.cashReceivedHint,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        _FieldSpec(
          key: 'reference',
          label: context.l10n.paymentReference,
          hint: context.l10n.paymentRef,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final cash = values['cash']!;
    final paymentRef = values['reference']!;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.confirmPurchase,
      rows: [
        (label: context.l10n.requestId, value: request.id),
        (label: context.l10n.sharesLabel, value: '${request.shares}'),
        if (request.memberNo != null)
          (label: context.l10n.memberNoLabel, value: request.memberNo!),
        (label: context.l10n.cashReceived, value: _amount(cash)),
        (label: context.l10n.paymentReference, value: paymentRef),
      ],
    );
    if (!confirmed || !mounted) return;
    final key = Idempotency.next();
    await _run(
      'purchase-${request.id}',
      () => ref
          .read(staffRepositoryProvider)
          .confirmPurchase(
            requestId: request.id,
            cashReceived: cash,
            paymentRef: paymentRef,
            idempotencyKey: key,
          ),
      success: context.l10n.purchaseConfirmed,
      refresh: () => ref.invalidate(pendingRequestsProvider),
    );
  }

  Future<void> _rejectPurchase(PendingPurchaseRequest request) async {
    final values = await _showFields(
      title: context.l10n.reject,
      fields: [
        _FieldSpec(
          key: 'reason',
          label: context.l10n.reason,
          hint: context.l10n.reasonHint,
          maxLines: 3,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.reject,
      rows: [
        (label: context.l10n.requestId, value: request.id),
        (label: context.l10n.sharesLabel, value: '${request.shares}'),
        (label: context.l10n.reason, value: values['reason']!),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'reject-${request.id}',
      () => ref
          .read(staffRepositoryProvider)
          .rejectPurchase(requestId: request.id, reason: values['reason']!),
      success: context.l10n.purchaseRejected,
      refresh: () => ref.invalidate(pendingRequestsProvider),
    );
  }

  Future<void> _postCash() async {
    final values = await _showFields(
      title: context.l10n.postCashEntry,
      fields: [
        _FieldSpec(
          key: 'amount',
          label: context.l10n.amount,
          hint: context.l10n.cashReceivedHint,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        _FieldSpec(
          key: 'category',
          label: context.l10n.category,
          hint: context.l10n.categoryDeposit,
        ),
        _FieldSpec(
          key: 'direction',
          label: context.l10n.direction,
          hint: context.l10n.cashDirectionIn,
        ),
        _FieldSpec(
          key: 'memo',
          label: context.l10n.memo,
          hint: context.l10n.noteHint,
          maxLines: 2,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.postCashEntry,
      rows: [
        (label: context.l10n.amount, value: _amount(values['amount']!)),
        (label: context.l10n.category, value: values['category']!),
        (label: context.l10n.direction, value: values['direction']!),
        (label: context.l10n.memo, value: values['memo']!),
      ],
    );
    if (!confirmed || !mounted) return;
    final key = Idempotency.next();
    await _run(
      'cash',
      () => ref
          .read(staffRepositoryProvider)
          .postCashEntry(
            category: values['category']!,
            direction: values['direction']!,
            amount: values['amount']!,
            memo: values['memo']!,
            idempotencyKey: key,
          ),
      success: context.l10n.cashPosted,
    );
  }

  Future<void> _redeemShares() async {
    final values = await _showFields(
      title: context.l10n.redeemShares,
      fields: [
        _FieldSpec(
          key: 'member',
          label: context.l10n.memberId,
          hint: context.l10n.memberIdHint,
        ),
        _FieldSpec(
          key: 'shares',
          label: context.l10n.sharesLabel,
          hint: context.l10n.sharesHint,
          keyboardType: TextInputType.number,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final shares = int.tryParse(values['shares']!) ?? 0;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.redeemShares,
      rows: [
        (label: context.l10n.memberId, value: values['member']!),
        (label: context.l10n.sharesLabel, value: '$shares'),
      ],
    );
    if (!confirmed || !mounted) return;
    final key = Idempotency.next();
    await _run(
      'redeem',
      () => ref
          .read(staffRepositoryProvider)
          .redeemShares(
            memberId: values['member']!,
            shares: shares,
            idempotencyKey: key,
          ),
      success: context.l10n.sharesRedeemed,
    );
  }

  Future<void> _setOfferPrice() async {
    final values = await _showFields(
      title: context.l10n.setOfferPrice,
      fields: [
        _FieldSpec(
          key: 'price',
          label: context.l10n.newPrice,
          hint: context.l10n.offerPriceHint,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        _FieldSpec(
          key: 'reason',
          label: context.l10n.reason,
          hint: context.l10n.reasonHint,
          maxLines: 3,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.setOfferPrice,
      rows: [
        (label: context.l10n.newPrice, value: _amount(values['price']!)),
        (label: context.l10n.reason, value: values['reason']!),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'price',
      () => ref
          .read(staffRepositoryProvider)
          .setOfferPrice(newPrice: values['price']!, reason: values['reason']!),
      success: context.l10n.priceUpdated,
    );
  }

  Future<void> _increaseAuthorizedShares() async {
    final values = await _showFields(
      title: context.l10n.increaseAuthorizedShares,
      fields: [
        _FieldSpec(
          key: 'shares',
          label: context.l10n.additionalShares,
          hint: context.l10n.sharesHint,
          keyboardType: TextInputType.number,
        ),
        _FieldSpec(
          key: 'reason',
          label: context.l10n.reason,
          hint: context.l10n.reasonHint,
          maxLines: 3,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final shares = int.tryParse(values['shares']!) ?? 0;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.increaseAuthorizedShares,
      rows: [
        (label: context.l10n.additionalShares, value: '$shares'),
        (label: context.l10n.reason, value: values['reason']!),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'authorized',
      () => ref
          .read(staffRepositoryProvider)
          .increaseAuthorizedShares(
            additional: shares,
            reason: values['reason']!,
          ),
      success: context.l10n.authorizedSharesUpdated,
    );
  }

  Future<void> _approve(StaffApproval approval) async {
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.approvals,
      rows: [
        (label: context.l10n.requestId, value: approval.id),
        (label: context.l10n.statusLabel, value: approval.action),
        ...approval.payload.entries.map(
          (entry) => (label: entry.key, value: '${entry.value}'),
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'approve-${approval.id}',
      () => ref.read(staffRepositoryProvider).approvePending(approval.id),
      success: context.l10n.approvalRecorded,
      refresh: () => ref.invalidate(approvalsProvider),
    );
  }

  Future<void> _rejectApproval(StaffApproval approval) async {
    final values = await _showFields(
      title: context.l10n.reject,
      fields: [
        _FieldSpec(
          key: 'reason',
          label: context.l10n.reason,
          hint: context.l10n.reasonHint,
          maxLines: 3,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final confirmed = await showConfirmationSheet(
      context,
      title: context.l10n.reject,
      rows: [
        (label: context.l10n.requestId, value: approval.id),
        (label: context.l10n.reason, value: values['reason']!),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'reject-approval-${approval.id}',
      () => ref
          .read(staffRepositoryProvider)
          .rejectPending(approvalId: approval.id, reason: values['reason']!),
      success: context.l10n.purchaseRejected,
      refresh: () => ref.invalidate(approvalsProvider),
    );
  }

  Future<void> _reviewMember(MemberQueueItem member, String decision) async {
    final values = await _showFields(
      title: decision == 'verified'
          ? context.l10n.verifyMember
          : context.l10n.rejectMember,
      fields: [
        _FieldSpec(
          key: 'note',
          label: context.l10n.note,
          hint: context.l10n.noteHint,
          maxLines: 3,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final confirmed = await showConfirmationSheet(
      context,
      title: decision == 'verified'
          ? context.l10n.verifyMember
          : context.l10n.rejectMember,
      rows: [
        (label: context.l10n.memberNoLabel, value: member.memberNo),
        (label: context.l10n.fullName, value: member.fullName),
        (label: context.l10n.statusLabel, value: decision),
        (label: context.l10n.note, value: values['note']!),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'review-${member.id}',
      () => ref
          .read(staffRepositoryProvider)
          .reviewMember(
            memberId: member.id,
            decision: decision,
            note: values['note']!,
          ),
      success: decision == 'verified'
          ? context.l10n.memberVerified
          : context.l10n.memberRejected,
      refresh: () => ref.invalidate(memberQueueProvider),
    );
  }

  Future<void> _reviewDeletionRequest(
    AccountDeletionRequest request,
    String decision,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.accountDeletionQueue),
        content: Text(
          decision == 'completed'
              ? context.l10n.accountDeletionStaffInfo
              : context.l10n.confirmDeletionReview,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(switch (decision) {
              'processing' => context.l10n.processDeletionRequest,
              'completed' => context.l10n.completeDeletionRequest,
              _ => context.l10n.reject,
            }),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _run(
      'deletion-${request.id}',
      () => ref
          .read(accountDeletionRepositoryProvider)
          .reviewRequest(requestId: request.id, decision: decision),
      success: context.l10n.deletionUpdated,
      refresh: () => ref.invalidate(staffAccountDeletionRequestsProvider),
    );
  }

  Future<void> _viewPhoto(MemberQueueItem member) async {
    final path = member.idPhotoPath;
    if (path == null || path.isEmpty) {
      _showMessage(context.l10n.photoUnavailable);
      return;
    }
    try {
      final url = await ref
          .read(staffRepositoryProvider)
          .createIdPhotoSignedUrl(path);
      if (!mounted) return;
      if (url == null) {
        _showMessage(context.l10n.photoUnavailable);
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: InteractiveViewer(
                  child: Image.network(
                    url,
                    errorBuilder: (context, error, stackTrace) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(context.l10n.photoUnavailable),
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.l10n.done),
              ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (mounted)
        _showMessage(failureMessage(context, FailureMapper.from(error)));
    }
  }

  Future<void> _openKycReview(KycReviewItem submission) async {
    await showDialog<void>(
      context: context,
      builder: (context) => KycSubmissionReviewDialog(
        repository: ref.read(staffRepositoryProvider),
        submissionId: submission.id,
        onChanged: () => ref.invalidate(kycReviewQueueProvider),
      ),
    );
    if (mounted) ref.invalidate(kycReviewQueueProvider);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.staffDashboard)),
        body: BrandedPageBackground(
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: ShimmerBox(height: 104),
          ),
        ),
      );
    }
    if (!profile.isStaff) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.staffDashboard)),
        body: BrandedPageBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.l10n.accessDenied,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
    if (profile.canSupportTasks && !_taskInitialized) {
      _taskInitialized = true;
      final onlyLoanOfficer =
          profile.hasRole(StaffRole.loanOfficer) &&
          !profile.hasRole(StaffRole.support) &&
          !profile.hasRole(StaffRole.admin);
      if (onlyLoanOfficer) _taskQueue = 'loans';
    }
    final taskCount = profile.canSupportTasks
        ? (ref
                  .watch(myTasksProvider(_allTaskFilter))
                  .valueOrNull
                  ?.activeCount ??
              0)
        : 0;
    final reviewers =
        (profile.hasRole(StaffRole.admin) || profile.hasRole(StaffRole.cashier))
        ? null
        : ref.watch(tradeReviewersProvider).valueOrNull;
    final isTradeReviewer =
        profile.hasRole(StaffRole.admin) ||
        profile.hasRole(StaffRole.cashier) ||
        (reviewers?.any(
              (reviewer) => reviewer.userId == profile.id && reviewer.reviewer,
            ) ??
            false);
    final tabs = <({String label, Widget view})>[
      (label: context.l10n.dashboard, view: _dashboardTab()),
      if (isTradeReviewer)
        (
          label:
              '${context.l10n.staffTradeRequestsTab}'
              '${_tradeUnreadBadge()}',
          view: const StaffShareRequestsTab(),
        ),
      if (profile.canRegistrationReview)
        (
          label:
              '${context.l10n.registrationReviewQueue}'
              '${_reviewerPendingBadge()}',
          view: _reviewerTab(),
        ),
      if (profile.canSupportTasks)
        (
          label:
              '${profile.hasRole(StaffRole.loanOfficer) && !profile.hasRole(StaffRole.support) ? context.l10n.loanOfficerTasks : context.l10n.supportTasks}'
              '${taskCount > 0 ? ' ($taskCount)' : ''}',
          view: _tasksTab(profile),
        ),
      if (profile.canTreasurer)
        (label: context.l10n.treasurerTools, view: _treasurerTab()),
      if (profile.hasRole(StaffRole.cashier))
        (
          label: context.l10n.cashierTools,
          view: _treasurerTab(showCashActions: false),
        ),
      if (profile.canFinanceRead &&
          (profile.hasRole(StaffRole.accountant) ||
              profile.hasRole(StaffRole.financeManager) ||
              profile.hasRole(StaffRole.admin)))
        (label: context.l10n.accountantTools, view: _accountantTab()),
      if (profile.canBoardChair)
        (label: context.l10n.boardChairTools, view: _boardTab()),
      if (profile.canSecretary)
        (label: context.l10n.secretaryTools, view: _secretaryTab()),
      if (profile.canControlCommittee)
        (label: context.l10n.controlCommitteeTools, view: _controlTab()),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient),
          ),
          title: Semantics(
            label: '${profile.fullName}, ${context.l10n.staffOnly}',
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.navyDeep,
                  child: Text(
                    profile.fullName.trim().isEmpty
                        ? '?'
                        : profile.fullName.trim().substring(0, 1).toUpperCase(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    profile.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(context.l10n.staffOnly),
                  backgroundColor: AppColors.gold,
                  labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.navyDeep,
                    fontWeight: FontWeight.w700,
                  ),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                ),
              ],
            ),
          ),
          bottom: TabBar(
            isScrollable: true,
            tabs: [for (final tab in tabs) Tab(text: tab.label)],
          ),
        ),
        body: BrandedPageBackground(
          child: TabBarView(children: [for (final tab in tabs) tab.view]),
        ),
      ),
    );
  }

  String _tradeUnreadBadge() {
    final count = ref.watch(staffTradeUnreadCountProvider).valueOrNull ?? 0;
    return count > 0 ? ' ($count)' : '';
  }

  String _reviewerPendingBadge() {
    final count = ref.watch(kycReviewQueueProvider).valueOrNull?.length ?? 0;
    return count > 0 ? ' ($count)' : '';
  }

  Widget _dashboardTab() {
    final profile = ref.watch(profileProvider).valueOrNull;
    final canFinance = profile?.canFinanceRead ?? false;
    final balance = canFinance ? ref.watch(balanceCheckProvider) : null;
    final share = ref.watch(shareStateControllerProvider);
    return RefreshIndicator(
      onRefresh: () async {
        if (canFinance) ref.invalidate(balanceCheckProvider);
        if (profile?.canSupportTasks ?? false) {
          ref.invalidate(myTasksProvider);
        }
        if (profile?.canRegistrationReview ?? false) {
          ref.invalidate(kycReviewQueueProvider);
        }
        if (profile?.canPurchaseDesk ?? false) {
          ref.invalidate(pendingRequestsProvider);
        }
        await ref.read(shareStateControllerProvider.notifier).refresh();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          share.when(
            data: (data) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.savings, color: AppColors.gold, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${context.l10n.currentShareValue}: ${Money.formatEtb(data.state.currentShareValue)}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            loading: () => const ShimmerBox(height: 72),
            error: (error, _) => AppErrorView(error: error),
          ),
          const SizedBox(height: 16),
          if (canFinance) ...[
            Text(
              context.l10n.balanceCheck,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            balance!.when(
              data: (checks) => checks.isEmpty
                  ? Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.check_circle,
                          color: AppColors.success,
                        ),
                        title: Text(context.l10n.allChecksPass),
                      ),
                    )
                  : Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.error_outline,
                              color: AppColors.alert,
                            ),
                            title: Text(context.l10n.failedChecks),
                          ),
                          for (final check in checks)
                            ListTile(
                              title: Text(check.checkCode),
                              subtitle: Text(
                                '${context.l10n.expected}: ${check.expected} · ${context.l10n.actual}: ${check.actual}',
                              ),
                            ),
                        ],
                      ),
                    ),
              loading: () => const ShimmerBox(height: 96),
              error: (error, _) => AppErrorView(
                error: error,
                onRetry: () => ref.invalidate(balanceCheckProvider),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => ref.invalidate(balanceCheckProvider),
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.balanceCheck),
            ),
          ] else
            ..._roleSummary(profile),
        ],
      ),
    );
  }

  List<Widget> _roleSummary(MemberProfile? profile) {
    if (profile == null) return const [];
    final cards = <Widget>[];
    if (profile.canRegistrationReview) {
      final queue = ref.watch(kycReviewQueueProvider);
      cards.add(
        Card(
          child: ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: Text(context.l10n.registrationReviewQueue),
            subtitle: Text(
              queue.when(
                data: (items) => context.l10n.kycPendingCount(items.length),
                loading: () => context.l10n.loadingLabel,
                error: (_, _) => context.l10n.loadFailed,
              ),
            ),
          ),
        ),
      );
    }
    if (profile.canSupportTasks) {
      final board = ref.watch(myTasksProvider(_allTaskFilter));
      cards.add(
        Card(
          child: ListTile(
            leading: const Icon(Icons.assignment_outlined),
            title: Text(context.l10n.supportTasks),
            subtitle: Text(
              board.when(
                data: (value) => context.l10n.myTasksSummary(
                  value.statusCounts['open'] ?? 0,
                  value.statusCounts['in_progress'] ?? 0,
                ),
                loading: () => context.l10n.loadingLabel,
                error: (_, _) => context.l10n.loadFailed,
              ),
            ),
          ),
        ),
      );
    }
    if (profile.canPurchaseDesk) {
      final pending = ref.watch(pendingRequestsProvider);
      cards.add(
        Card(
          child: ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(context.l10n.pendingRequests),
            subtitle: Text(
              pending.when(
                data: (items) => context.l10n.kycPendingCount(items.length),
                loading: () => context.l10n.loadingLabel,
                error: (_, _) => context.l10n.loadFailed,
              ),
            ),
          ),
        ),
      );
    }
    if (cards.isEmpty) {
      cards.add(
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(context.l10n.staffDashboard),
          ),
        ),
      );
    }
    return cards;
  }

  Widget _treasurerTab({bool showCashActions = true}) {
    final pending = ref.watch(pendingRequestsProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(pendingRequestsProvider),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (showCashActions) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _busy.contains('cash') ? null : _postCash,
                  icon: const Icon(Icons.add_card),
                  label: Text(context.l10n.postCashEntry),
                ),
                OutlinedButton.icon(
                  onPressed: _busy.contains('redeem') ? null : _redeemShares,
                  icon: const Icon(Icons.currency_exchange),
                  label: Text(context.l10n.redeemShares),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Text(
            context.l10n.pendingRequests,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          pending.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.noData)),
                    ),
                  )
                : Column(
                    children: [
                      for (final request in items)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  [
                                        if (request.memberNo != null)
                                          request.memberNo!,
                                        if (request.fullName != null)
                                          request.fullName!,
                                      ]
                                      .where((value) => value.isNotEmpty)
                                      .join(' · '),
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(context.l10n.shareCount(request.shares)),
                                if (request.createdAt != null)
                                  Text(
                                    AddisTime.format(request.createdAt!),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ElevatedButton(
                                      onPressed:
                                          _busy.contains(
                                            'purchase-${request.id}',
                                          )
                                          ? null
                                          : () => _confirmPurchase(request),
                                      child:
                                          _busy.contains(
                                            'purchase-${request.id}',
                                          )
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Text(context.l10n.confirmPurchase),
                                    ),
                                    OutlinedButton(
                                      onPressed:
                                          _busy.contains('reject-${request.id}')
                                          ? null
                                          : () => _rejectPurchase(request),
                                      child: Text(context.l10n.reject),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 120),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(pendingRequestsProvider),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewerTab() {
    final queue = ref.watch(kycReviewQueueProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(kycReviewQueueProvider),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.l10n.registrationReviewQueue,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.reviewerQueueHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in const [
                'all',
                'submitted',
                'in_review',
                'needs_changes',
              ])
                ChoiceChip(
                  label: Text(_reviewerFilterLabel(filter)),
                  selected: _reviewerFilter == filter,
                  onSelected: (_) => setState(() => _reviewerFilter = filter),
                ),
            ],
          ),
          const SizedBox(height: 12),
          queue.when(
            data: (items) {
              final filtered = _reviewerFilter == 'all'
                  ? items
                  : items
                        .where((item) => item.status == _reviewerFilter)
                        .toList();
              if (filtered.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        context.l10n.kycQueueEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final submission in filtered)
                    Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text('#${submission.version}'),
                        ),
                        title: Text(submission.fullName),
                        subtitle: Text(
                          [
                            submission.memberNo,
                            _kycStatusLabel(submission.status),
                            context.l10n.kycAgeHours(submission.ageHours),
                            if (submission.version > 1)
                              context.l10n.kycResubmission,
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openKycReview(submission),
                      ),
                    ),
                ],
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(kycReviewQueueProvider),
            ),
          ),
        ],
      ),
    );
  }

  String _reviewerFilterLabel(String filter) => switch (filter) {
    'submitted' => context.l10n.kycSubmitted,
    'in_review' => context.l10n.kycInReview,
    'needs_changes' => context.l10n.kycNeedsChanges,
    _ => context.l10n.allStatuses,
  };

  String _queueLabel(String queue) => switch (queue) {
    'account' => context.l10n.queueAccount,
    'payments' => context.l10n.queuePayments,
    'kyc_follow_up' => context.l10n.queueKycFollowUp,
    'loans' => context.l10n.queueLoans,
    _ => context.l10n.queueGeneral,
  };

  String _priorityLabel(String priority) => switch (priority) {
    'low' => context.l10n.priorityLow,
    'high' => context.l10n.priorityHigh,
    'urgent' => context.l10n.priorityUrgent,
    _ => context.l10n.priorityNormal,
  };

  String _taskStatusLabel(String status) => switch (status) {
    'open' => context.l10n.taskStatusOpen,
    'in_progress' => context.l10n.taskStatusInProgress,
    'done' => context.l10n.taskStatusDone,
    'cancelled' => context.l10n.taskStatusCancelled,
    _ => status,
  };

  Widget _tasksTab(MemberProfile profile) {
    final filter = (queue: _taskQueue, status: _taskStatus);
    final board = ref.watch(myTasksProvider(filter));
    const queues = ['general', 'account', 'payments', 'kyc_follow_up', 'loans'];
    const statuses = ['open', 'in_progress', 'done', 'cancelled'];
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(myTasksProvider),
      child: board.when(
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              context.l10n.supportTasks,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.tasksQueueHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        '${context.l10n.allTasks} (${data.activeCount})',
                      ),
                      selected: _taskQueue == null,
                      onSelected: (_) => setState(() => _taskQueue = null),
                    ),
                  ),
                  for (final queue in queues)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          '${_queueLabel(queue)} '
                          '(${data.queueCounts[queue] ?? 0})',
                        ),
                        selected: _taskQueue == queue,
                        onSelected: (_) => setState(
                          () => _taskQueue = _taskQueue == queue ? null : queue,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(context.l10n.allStatuses),
                      selected: _taskStatus == null,
                      onSelected: (_) => setState(() => _taskStatus = null),
                    ),
                  ),
                  for (final status in statuses)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          '${_taskStatusLabel(status)} '
                          '(${data.statusCounts[status] ?? 0})',
                        ),
                        selected: _taskStatus == status,
                        onSelected: (_) => setState(
                          () => _taskStatus = _taskStatus == status
                              ? null
                              : status,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (data.items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      context.l10n.noTasks,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              for (final task in data.items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Chip(label: Text(_taskStatusLabel(task.status))),
                          ],
                        ),
                        if (task.description != null &&
                            task.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(task.description!),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Chip(label: Text(_queueLabel(task.queue))),
                            Chip(label: Text(_priorityLabel(task.priority))),
                            if (task.createdAt != null)
                              Text(
                                AddisTime.format(task.createdAt!),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _taskActions(task),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppErrorView(
          error: error,
          onRetry: () => ref.invalidate(myTasksProvider),
        ),
      ),
    );
  }

  List<Widget> _taskActions(StaffTask task) {
    ButtonStyleButton button(
      String label,
      String nextStatus, {
      bool primary = false,
      IconData? icon,
    }) {
      final key = 'task-${task.id}-$nextStatus';
      final busy = _busy.contains(key);
      final onPressed = busy ? null : () => _updateTask(task, nextStatus);
      final child = busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label);
      if (primary) {
        return FilledButton.icon(
          onPressed: onPressed,
          icon: icon == null ? const Icon(Icons.check) : Icon(icon),
          label: child,
        );
      }
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const Icon(Icons.swap_horiz) : Icon(icon),
        label: child,
      );
    }

    return switch (task.status) {
      'open' => [
        button(
          context.l10n.startTask,
          'in_progress',
          primary: true,
          icon: Icons.play_arrow,
        ),
        button(
          context.l10n.cancelTask,
          'cancelled',
          icon: Icons.cancel_outlined,
        ),
      ],
      'in_progress' => [
        button(
          context.l10n.completeTask,
          'done',
          primary: true,
          icon: Icons.task_alt,
        ),
        button(context.l10n.reopenTask, 'open', icon: Icons.undo),
      ],
      'done' => [
        button(
          context.l10n.reopenTask,
          'in_progress',
          primary: true,
          icon: Icons.replay,
        ),
      ],
      'cancelled' => [
        button(
          context.l10n.reopenTask,
          'open',
          primary: true,
          icon: Icons.replay,
        ),
      ],
      _ => const [],
    };
  }

  Future<void> _updateTask(StaffTask task, String status) async {
    final key = 'task-${task.id}-$status';
    setState(() => _busy.add(key));
    try {
      await ref
          .read(staffRepositoryProvider)
          .updateMyTask(taskId: task.id, status: status);
      ref
        ..invalidate(myTasksProvider)
        ..invalidate(adminTasksProvider);
      if (!mounted) return;
      _showMessage(context.l10n.tasksUpdated);
    } catch (error) {
      if (mounted) {
        _showMessage(failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  Widget _accountantTab() {
    final balance = ref.watch(balanceCheckProvider);
    final ledger = ref.watch(accountingCashLedgerProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(balanceCheckProvider)
          ..invalidate(accountingCashLedgerProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.l10n.balanceCheck,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          balance.when(
            data: (checks) => checks.isEmpty
                ? Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                      ),
                      title: Text(context.l10n.allChecksPass),
                    ),
                  )
                : Card(
                    child: Column(
                      children: [
                        for (final check in checks)
                          ListTile(
                            title: Text(check.checkCode),
                            subtitle: Text(
                              '${context.l10n.expected}: ${check.expected} · ${context.l10n.actual}: ${check.actual}',
                            ),
                          ),
                      ],
                    ),
                  ),
            loading: () => const ShimmerBox(height: 96),
            error: (error, _) => AppErrorView(error: error),
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.cashLedger,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          ledger.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.noCashEntries)),
                    ),
                  )
                : Column(
                    children: [
                      for (final entry in items)
                        Card(
                          child: ListTile(
                            leading: Icon(
                              entry.direction == 'in'
                                  ? Icons.south_west
                                  : Icons.north_east,
                              color: entry.direction == 'in'
                                  ? AppColors.success
                                  : AppColors.alert,
                            ),
                            title: Text(entry.category),
                            subtitle: Text(
                              [
                                if (entry.memo != null &&
                                    entry.memo!.isNotEmpty)
                                  entry.memo!,
                                if (entry.createdAt != null)
                                  AddisTime.format(entry.createdAt!),
                              ].join(' · '),
                            ),
                            trailing: Text(
                              Money.formatEtb(entry.amount),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 120),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(accountingCashLedgerProvider),
            ),
          ),
        ],
      ),
    );
  }

  Widget _boardTab() {
    final approvals = ref.watch(approvalsProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(approvalsProvider),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: _busy.contains('price') ? null : _setOfferPrice,
                icon: const Icon(Icons.price_change_outlined),
                label: Text(context.l10n.setOfferPrice),
              ),
              OutlinedButton.icon(
                onPressed: _busy.contains('authorized')
                    ? null
                    : _increaseAuthorizedShares,
                icon: const Icon(Icons.add_chart),
                label: Text(context.l10n.increaseAuthorizedShares),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.approvals,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          approvals.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.noData)),
                    ),
                  )
                : Column(
                    children: [
                      for (final approval in items)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  approval.action,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  '${context.l10n.statusLabel}: ${approval.status}',
                                ),
                                if (approval.createdAt != null)
                                  Text(
                                    AddisTime.format(approval.createdAt!),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ElevatedButton(
                                      onPressed:
                                          _busy.contains(
                                            'approve-${approval.id}',
                                          )
                                          ? null
                                          : () => _approve(approval),
                                      child: Text(context.l10n.confirm),
                                    ),
                                    OutlinedButton(
                                      onPressed:
                                          _busy.contains(
                                            'reject-approval-${approval.id}',
                                          )
                                          ? null
                                          : () => _rejectApproval(approval),
                                      child: Text(context.l10n.reject),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 120),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(approvalsProvider),
            ),
          ),
        ],
      ),
    );
  }

  Widget _secretaryTab() {
    final queue = ref.watch(memberQueueProvider);
    final kycQueue = ref.watch(kycReviewQueueProvider);
    final deletionRequests = ref.watch(staffAccountDeletionRequestsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(memberQueueProvider)
          ..invalidate(staffAccountDeletionRequestsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.l10n.memberQueue,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          queue.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.noData)),
                    ),
                  )
                : Column(
                    children: [
                      for (final member in items)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member.fullName,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  '${context.l10n.memberNoLabel}: ${member.memberNo}',
                                ),
                                if (member.phone != null) Text(member.phone!),
                                if (member.town != null) Text(member.town!),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => _viewPhoto(member),
                                      icon: const Icon(Icons.badge_outlined),
                                      label: Text(context.l10n.viewPhoto),
                                    ),
                                    ElevatedButton(
                                      onPressed:
                                          _busy.contains('review-${member.id}')
                                          ? null
                                          : () => _reviewMember(
                                              member,
                                              'verified',
                                            ),
                                      child: Text(context.l10n.verifyMember),
                                    ),
                                    OutlinedButton(
                                      onPressed:
                                          _busy.contains('review-${member.id}')
                                          ? null
                                          : () => _reviewMember(
                                              member,
                                              'rejected',
                                            ),
                                      child: Text(context.l10n.rejectMember),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 120),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(memberQueueProvider),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n.kycReviewQueueTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          kycQueue.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.kycQueueEmpty)),
                    ),
                  )
                : Column(
                    children: [
                      for (final submission in items)
                        Card(
                          child: ListTile(
                            title: Text(submission.fullName),
                            subtitle: Text(
                              '${submission.memberNo} · '
                              '${_kycStatusLabel(submission.status)} · '
                              '${context.l10n.kycAgeHours(submission.ageHours)}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _openKycReview(submission),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 120),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(kycReviewQueueProvider),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n.accountDeletionQueue,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            color: AppColors.tint,
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.navy),
              title: Text(context.l10n.accountDeletionStaffInfo),
            ),
          ),
          const SizedBox(height: 8),
          deletionRequests.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.noData)),
                    ),
                  )
                : Column(
                    children: [
                      for (final request in items)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  request.memberNo ??
                                      context.l10n.accountDeletionStatus,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  accountDeletionStatusText(
                                    context,
                                    request.status,
                                  ),
                                ),
                                if (request.requestedAt != null)
                                  Text(
                                    AddisTime.format(request.requestedAt!),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (request.status ==
                                        AccountDeletionStatus.pending) ...[
                                      ElevatedButton(
                                        onPressed:
                                            _busy.contains(
                                              'deletion-${request.id}',
                                            )
                                            ? null
                                            : () => _reviewDeletionRequest(
                                                request,
                                                'processing',
                                              ),
                                        child: Text(
                                          context.l10n.processDeletionRequest,
                                        ),
                                      ),
                                      OutlinedButton(
                                        onPressed:
                                            _busy.contains(
                                              'deletion-${request.id}',
                                            )
                                            ? null
                                            : () => _reviewDeletionRequest(
                                                request,
                                                'rejected',
                                              ),
                                        child: Text(context.l10n.reject),
                                      ),
                                    ],
                                    if (request.status ==
                                        AccountDeletionStatus.processing)
                                      ElevatedButton(
                                        onPressed:
                                            _busy.contains(
                                              'deletion-${request.id}',
                                            )
                                            ? null
                                            : () => _reviewDeletionRequest(
                                                request,
                                                'completed',
                                              ),
                                        child: Text(
                                          context.l10n.completeDeletionRequest,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 120),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () =>
                  ref.invalidate(staffAccountDeletionRequestsProvider),
            ),
          ),
        ],
      ),
    );
  }

  String _kycStatusLabel(String status) => switch (status) {
    'submitted' => context.l10n.kycSubmitted,
    'in_review' => context.l10n.kycInReview,
    'needs_changes' => context.l10n.kycNeedsChanges,
    _ => status,
  };

  Widget _controlTab() {
    final audit = ref.watch(auditLogProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(auditLogProvider),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.tint,
            child: ListTile(
              leading: const Icon(
                Icons.visibility_outlined,
                color: AppColors.navy,
              ),
              title: Text(context.l10n.readOnlyNotice),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.balanceCheck,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          ref
              .watch(balanceCheckProvider)
              .when(
                data: (checks) => checks.isEmpty
                    ? Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.check_circle,
                            color: AppColors.success,
                          ),
                          title: Text(context.l10n.allChecksPass),
                        ),
                      )
                    : Card(
                        child: Column(
                          children: [
                            for (final check in checks)
                              ListTile(
                                title: Text(check.checkCode),
                                subtitle: Text(
                                  '${context.l10n.expected}: ${check.expected} · ${context.l10n.actual}: ${check.actual}',
                                ),
                              ),
                          ],
                        ),
                      ),
                loading: () => const ShimmerBox(height: 96),
                error: (error, _) => AppErrorView(error: error),
              ),
          const SizedBox(height: 16),
          Text(
            context.l10n.auditLog,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          audit.when(
            data: (items) => items.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(child: Text(context.l10n.noAuditEntries)),
                    ),
                  )
                : Column(
                    children: [
                      for (final entry in items)
                        Card(
                          child: ListTile(
                            title: Text('${entry.action} · ${entry.entity}'),
                            subtitle: Text(
                              [
                                if (entry.actor != null) entry.actor!,
                                if (entry.createdAt != null)
                                  AddisTime.format(entry.createdAt!),
                              ].join(' · '),
                            ),
                          ),
                        ),
                    ],
                  ),
            loading: () => const ShimmerBox(height: 96),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(auditLogProvider),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, String>?> _showFields({
    required String title,
    required List<_FieldSpec> fields,
  }) {
    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _FieldsDialog(title: title, fields: fields),
    );
  }

  static String _amount(String value) {
    try {
      return Money.formatEtb(value);
    } catch (_) {
      return value;
    }
  }
}

class _FieldSpec {
  const _FieldSpec({
    required this.key,
    required this.label,
    this.hint,
    this.maxLines = 1,
    this.keyboardType,
  });

  final String key;
  final String label;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboardType;
}

class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog({required this.title, required this.fields});

  final String title;
  final List<_FieldSpec> fields;

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.fields) field.key: TextEditingController(),
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final field in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: _controllers[field.key],
                    keyboardType: field.keyboardType,
                    maxLines: field.maxLines,
                    decoration: InputDecoration(
                      labelText: field.label,
                      hintText: field.hint,
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? context.l10n.requiredField
                        : null,
                  ),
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
        ElevatedButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop({
              for (final entry in _controllers.entries)
                entry.key: entry.value.text.trim(),
            });
          },
          child: Text(context.l10n.continueLabel),
        ),
      ],
    );
  }
}
