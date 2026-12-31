import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:maida_sacco/core/errors/app_failure.dart';
import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/idempotency.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/auth/domain/member_profile.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

class StaffShareRequestsTab extends ConsumerStatefulWidget {
  const StaffShareRequestsTab({super.key});

  @override
  ConsumerState<StaffShareRequestsTab> createState() =>
      _StaffShareRequestsTabState();
}

class _StaffShareRequestsTabState extends ConsumerState<StaffShareRequestsTab> {
  static const filters = [
    'open',
    'in_review',
    'mine',
    'completed',
    'rejected',
    'all',
  ];
  String _filter = 'open';
  final Set<String> _busy = <String>{};

  void _showMessage(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _run(
    String key,
    Future<Object?> Function() action, {
    required String success,
    String? requestId,
  }) async {
    if (_busy.contains(key)) return;
    setState(() => _busy.add(key));
    try {
      await action();
      if (!mounted) return;
      refreshTradeStaffData(ref, requestId: requestId);
      _showMessage(success);
    } catch (error) {
      if (mounted) {
        _showMessage(failureMessage(context, FailureMapper.from(error)));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(staffTradeInboxProvider)
      ..invalidate(staffTradeUnreadCountProvider);
    try {
      await ref.read(staffTradeInboxProvider(_filter).future);
    } catch (_) {
      // Error state is rendered by the FutureProvider.
    }
  }

  Future<String?> _promptText({
    required String title,
    required String label,
    String? hint,
    String initial = '',
    bool required = true,
    int maxLines = 1,
    String? requiredMessage,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _TextPromptDialog(
        title: title,
        label: label,
        hint: hint,
        initial: initial,
        required: required,
        maxLines: maxLines,
        requiredMessage: requiredMessage,
      ),
    );
  }

  Future<bool> _confirm({
    required String title,
    required List<({String label, String value})> rows,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        row.label,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        row.value,
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const Key('staff-trade-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _take(TradeRequest request) async {
    await _run(
      'take-${request.id}',
      () => ref.read(shareTradeRepositoryProvider).takeRequest(request.id),
      success: context.l10n.staffTradeTaken,
      requestId: request.id,
    );
  }

  Future<void> _approve(TradeRequest request) async {
    final l10n = context.l10n;
    var paymentRef = request.paymentReference;
    if (request.type == TradeType.buy &&
        (paymentRef == null || paymentRef.trim().isEmpty)) {
      final entered = await _promptText(
        title: l10n.staffTradeApproveTitle,
        label: l10n.tradePaymentReference,
        hint: l10n.tradePaymentReferenceHint,
        requiredMessage: l10n.tradePaymentReferenceRequired,
      );
      if (entered == null || !mounted) return;
      paymentRef = entered;
    }
    if (!mounted) return;
    final confirmed = await _confirm(
      title: l10n.staffTradeApproveTitle,
      rows: [
        if ((request.memberName ?? '').isNotEmpty)
          (label: l10n.tradeReceiptMember, value: request.memberName!),
        if ((request.memberNo ?? '').isNotEmpty)
          (label: l10n.memberNoLabel, value: request.memberNo!),
        (label: l10n.tradeType, value: tradeTypeLabel(context, request.type)),
        (label: l10n.tradeShares, value: '${request.sharesRequested}'),
        if (request.quotedPrice != null)
          (
            label: l10n.tradeQuotedPrice,
            value: Money.formatEtb(request.quotedPrice!),
          ),
        if (paymentRef != null && paymentRef.trim().isNotEmpty)
          (label: l10n.tradePaymentReference, value: paymentRef.trim()),
      ],
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy.add('approve-${request.id}'));
    try {
      final result = await ref
          .read(shareTradeRepositoryProvider)
          .approveRequest(
            requestId: request.id,
            idempotencyKey: Idempotency.next(),
            paymentReference: paymentRef,
          );
      if (!mounted) return;
      refreshTradeStaffData(ref, requestId: request.id);
      final receipt = result.receiptNumber;
      _showMessage(
        l10n.staffTradeApproved(receipt),
        action: SnackBarAction(
          label: l10n.tradeViewReceipt,
          onPressed: () =>
              context.push('/market/requests/${request.id}/receipt'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final failure = FailureMapper.from(error);
      _showMessage(failureMessage(context, failure));
      if (failure is SecondConfirmationFailure) {
        refreshTradeStaffData(ref, requestId: request.id);
      }
    } finally {
      if (mounted) setState(() => _busy.remove('approve-${request.id}'));
    }
  }

  Future<void> _secondConfirm(TradeRequest request) async {
    final l10n = context.l10n;
    final confirmed = await _confirm(
      title: l10n.staffTradeConfirmApproval,
      rows: [
        if ((request.memberName ?? '').isNotEmpty)
          (label: l10n.tradeReceiptMember, value: request.memberName!),
        (label: l10n.tradeShares, value: '${request.sharesRequested}'),
        (
          label: l10n.staffTradeApprovalLimit,
          value: l10n.staffTradeApprovalLimitHint,
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'confirm-${request.id}',
      () => ref.read(shareTradeRepositoryProvider).confirmApproval(request.id),
      success: l10n.staffTradeConfirmed,
      requestId: request.id,
    );
  }

  Future<void> _reject(TradeRequest request) async {
    final l10n = context.l10n;
    final reason = await _promptText(
      title: l10n.staffTradeRejectTitle,
      label: l10n.staffTradeRejectReason,
      maxLines: 3,
      requiredMessage: l10n.requiredField,
    );
    if (reason == null || !mounted) return;
    final confirmed = await _confirm(
      title: l10n.staffTradeRejectTitle,
      rows: [
        if ((request.memberName ?? '').isNotEmpty)
          (label: l10n.tradeReceiptMember, value: request.memberName!),
        (label: l10n.tradeShares, value: '${request.sharesRequested}'),
        (label: l10n.staffTradeRejectReason, value: reason),
      ],
    );
    if (!confirmed || !mounted) return;
    await _run(
      'reject-${request.id}',
      () => ref
          .read(shareTradeRepositoryProvider)
          .rejectRequest(requestId: request.id, reason: reason),
      success: l10n.staffTradeRejected,
      requestId: request.id,
    );
  }

  Future<void> _setPaymentReference(TradeRequest request) async {
    final l10n = context.l10n;
    final value = await _promptText(
      title: l10n.tradeSetPaymentReference,
      label: l10n.tradePaymentReference,
      hint: l10n.tradePaymentReferenceHint,
      initial: request.paymentReference ?? '',
      requiredMessage: l10n.tradePaymentReferenceRequired,
    );
    if (value == null || !mounted) return;
    await _run(
      'payment-${request.id}',
      () => ref
          .read(shareTradeRepositoryProvider)
          .setPaymentReference(requestId: request.id, paymentReference: value),
      success: l10n.tradePaymentReferenceSaved,
      requestId: request.id,
    );
  }

  Future<void> _assign(TradeRequest request) async {
    final l10n = context.l10n;
    List<TradeReviewer> reviewers;
    try {
      reviewers = await ref.read(tradeReviewersProvider.future);
    } catch (error) {
      if (mounted) {
        _showMessage(failureMessage(context, FailureMapper.from(error)));
      }
      return;
    }
    if (!mounted) return;
    final active = reviewers.where((r) => r.active).toList();
    final selected = await showDialog<TradeReviewer>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.staffTradeAssignTitle),
        content: SizedBox(
          width: 340,
          child: active.isEmpty
              ? Text(l10n.staffTradeAssignNone)
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final reviewer in active)
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          child: Text(
                            reviewer.displayName.trim().isEmpty
                                ? '?'
                                : reviewer.displayName.trim()[0].toUpperCase(),
                          ),
                        ),
                        title: Text(reviewer.displayName),
                        subtitle: Text(
                          [
                            if (reviewer.email.isNotEmpty) reviewer.email,
                            if (reviewer.roles.isNotEmpty)
                              reviewer.roles.join(', '),
                            if (reviewer.reviewer) l10n.tradeReviewers,
                          ].join(' · '),
                        ),
                        trailing: request.assignedTo == reviewer.userId
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(reviewer),
                      ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    await _run(
      'assign-${request.id}',
      () => ref
          .read(shareTradeRepositoryProvider)
          .assignRequest(requestId: request.id, assigneeId: selected.userId),
      success: l10n.staffTradeAssigned,
      requestId: request.id,
    );
  }

  Future<void> _openReviewers() async {
    await showDialog<void>(
      context: context,
      builder: (context) => const _ReviewersDialog(),
    );
    if (mounted) ref.invalidate(tradeReviewersProvider);
  }

  String _filterLabel(BuildContext context, String filter) {
    final l10n = context.l10n;
    return switch (filter) {
      'open' => l10n.staffTradeFilterOpen,
      'in_review' => l10n.staffTradeFilterInReview,
      'mine' => l10n.staffTradeFilterMine,
      'completed' => l10n.staffTradeFilterCompleted,
      'rejected' => l10n.staffTradeFilterRejected,
      _ => l10n.staffTradeFilterAll,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider).valueOrNull;
    final inboxAsync = ref.watch(staffTradeInboxProvider(_filter));
    final isAdmin = profile?.hasRole(StaffRole.admin) ?? false;
    final inbox = inboxAsync.valueOrNull;
    final counts = inbox?.counts ?? const <String, int>{};
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.staffTradeInboxTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if ((inbox?.unreadTotal ?? 0) > 0) ...[
                          const SizedBox(width: 8),
                          TradeUnreadBadge(count: inbox!.unreadTotal),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.staffTradeRequestsTab}: ${l10n.tradeFinalPriceNote}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (isAdmin) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('staff-trade-reviewers-button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: _openReviewers,
                  icon: const Icon(Icons.group_add_outlined, size: 17),
                  label: Text(l10n.tradeReviewers),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('staff-trade-filter-$filter'),
                      label: Text(
                        counts.containsKey(filter)
                            ? '${_filterLabel(context, filter)} (${counts[filter]})'
                            : _filterLabel(context, filter),
                      ),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                  ),
              ],
            ),
          ),
          if ((inbox?.unreadTotal ?? 0) > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.mark_chat_unread_outlined,
                  size: 16,
                  color: AppColors.darkGold,
                ),
                const SizedBox(width: 6),
                Text(
                  l10n.tradeUnread(inbox!.unreadTotal),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.darkGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          inboxAsync.when(
            data: (data) {
              if (data.items.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 36,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 42,
                          color: AppColors.slate.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.staffTradeInboxEmpty,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final request in data.items) ...[
                    _requestCard(context, request, profile, isAdmin),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
            loading: () => Column(
              children: const [
                ShimmerBox(height: 160),
                SizedBox(height: 10),
                ShimmerBox(height: 160),
              ],
            ),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () => ref.invalidate(staffTradeInboxProvider(_filter)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestCard(
    BuildContext context,
    TradeRequest request,
    MemberProfile? profile,
    bool isAdmin,
  ) {
    final l10n = context.l10n;
    final active = request.isActive;
    final assigning = _busy.contains('assign-${request.id}');
    final busy = _busy.any((key) => key.endsWith('-${request.id}'));
    final ownConfirmation = request.secondConfirmedBy == profile?.id;
    final canApprove = active && !ownConfirmation;
    return TradeRequestCard(
      key: Key('staff-trade-card-${request.id}'),
      request: request,
      showMember: true,
      actions: [
        OutlinedButton.icon(
          key: Key('staff-trade-chat-${request.id}'),
          onPressed: () => context.push('/market/requests/${request.id}'),
          icon: const Icon(Icons.chat_bubble_outline, size: 16),
          label: Text(l10n.staffTradeOpenChat),
        ),
        if (active) ...[
          if (request.assignedTo != profile?.id)
            OutlinedButton.icon(
              key: Key('staff-trade-take-${request.id}'),
              onPressed: busy ? null : () => _take(request),
              icon: const Icon(Icons.pan_tool_alt_outlined, size: 16),
              label: Text(l10n.staffTradeTake),
            ),
          if (isAdmin)
            OutlinedButton.icon(
              key: Key('staff-trade-assign-${request.id}'),
              onPressed: busy || assigning ? null : () => _assign(request),
              icon: const Icon(Icons.person_add_alt_outlined, size: 16),
              label: Text(l10n.staffTradeAssign),
            ),
          if (request.type == TradeType.buy)
            OutlinedButton.icon(
              key: Key('staff-trade-payment-${request.id}'),
              onPressed: busy ? null : () => _setPaymentReference(request),
              icon: const Icon(Icons.payments_outlined, size: 16),
              label: Text(
                (request.paymentReference ?? '').isEmpty
                    ? l10n.tradeSetPaymentReference
                    : l10n.tradePaymentReference,
              ),
            ),
          if (request.secondConfirmedBy == null)
            OutlinedButton.icon(
              key: Key('staff-trade-confirm-${request.id}'),
              onPressed: busy ? null : () => _secondConfirm(request),
              icon: const Icon(Icons.verified_outlined, size: 16),
              label: Text(l10n.staffTradeConfirmApproval),
            )
          else
            Chip(
              avatar: const Icon(
                Icons.verified,
                size: 15,
                color: AppColors.success,
              ),
              label: Text(
                ownConfirmation
                    ? l10n.staffTradeConfirmed
                    : '${l10n.tradeReceiptServedBy}: '
                          '${request.secondConfirmedBy}',
              ),
              visualDensity: VisualDensity.compact,
            ),
          FilledButton.icon(
            key: Key('staff-trade-approve-${request.id}'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: busy || !canApprove ? null : () => _approve(request),
            icon: _busy.contains('approve-${request.id}')
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline, size: 17),
            label: Text(l10n.staffTradeApprove),
          ),
          OutlinedButton.icon(
            key: Key('staff-trade-reject-${request.id}'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.alert,
              side: const BorderSide(color: AppColors.alert),
            ),
            onPressed: busy ? null : () => _reject(request),
            icon: const Icon(Icons.close, size: 17),
            label: Text(l10n.reject),
          ),
        ],
        if (request.status == TradeStatus.completed &&
            (request.receiptNumber ?? '').isNotEmpty)
          FilledButton.tonalIcon(
            key: Key('staff-trade-receipt-${request.id}'),
            onPressed: () =>
                context.push('/market/requests/${request.id}/receipt'),
            icon: const Icon(Icons.receipt_long, size: 17),
            label: Text(l10n.tradeViewReceipt),
          ),
      ],
    );
  }
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.label,
    this.hint,
    this.initial = '',
    this.required = true,
    this.maxLines = 1,
    this.requiredMessage,
  });

  final String title;
  final String label;
  final String? hint;
  final String initial;
  final bool required;
  final int maxLines;
  final String? requiredMessage;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('staff-trade-text-field'),
          controller: _controller,
          autofocus: true,
          maxLines: widget.maxLines,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
          ),
          validator: (value) {
            if (!widget.required) return null;
            return (value ?? '').trim().isEmpty
                ? (widget.requiredMessage ?? context.l10n.requiredField)
                : null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          key: const Key('staff-trade-text-submit'),
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(_controller.text.trim());
          },
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}

class _ReviewersDialog extends ConsumerStatefulWidget {
  const _ReviewersDialog();

  @override
  ConsumerState<_ReviewersDialog> createState() => _ReviewersDialogState();
}

class _ReviewersDialogState extends ConsumerState<_ReviewersDialog> {
  final Set<String> _saving = <String>{};

  Future<void> _toggle(TradeReviewer reviewer, bool enabled) async {
    if (_saving.contains(reviewer.userId)) return;
    setState(() => _saving.add(reviewer.userId));
    try {
      await ref
          .read(shareTradeRepositoryProvider)
          .setReviewer(userId: reviewer.userId, enabled: enabled);
      if (!mounted) return;
      ref.invalidate(tradeReviewersProvider);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.tradeReviewerGranted)),
        );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureMessage(context, FailureMapper.from(error))),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(reviewer.userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reviewersAsync = ref.watch(tradeReviewersProvider);
    return AlertDialog(
      title: Text(l10n.tradeReviewersTitle),
      content: SizedBox(
        width: 380,
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tradeReviewersSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: reviewersAsync.when(
                data: (items) {
                  if (items.isEmpty) {
                    return Center(child: Text(l10n.staffTradeAssignNone));
                  }
                  return ListView(
                    children: [
                      for (final reviewer in items)
                        SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(reviewer.displayName),
                          subtitle: Text(
                            [
                              if (reviewer.email.isNotEmpty) reviewer.email,
                              if (reviewer.roles.isNotEmpty)
                                reviewer.roles.join(', '),
                            ].join(' · '),
                          ),
                          value: reviewer.reviewer,
                          onChanged: _saving.contains(reviewer.userId)
                              ? null
                              : (value) => _toggle(reviewer, value),
                        ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(tradeReviewersProvider),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.done),
        ),
      ],
    );
  }
}
