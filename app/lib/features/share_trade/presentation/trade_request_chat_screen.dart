import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:maida_sacco/core/errors/failure_l10n.dart';
import 'package:maida_sacco/core/errors/failure_mapper.dart';
import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/core/widgets/app_error_view.dart';
import 'package:maida_sacco/core/widgets/branded_page_background.dart';
import 'package:maida_sacco/core/widgets/shimmer_box.dart';
import 'package:maida_sacco/features/auth/presentation/auth_providers.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';
import 'package:maida_sacco/features/share_trade/presentation/share_trade_providers.dart';
import 'package:maida_sacco/features/share_trade/presentation/widgets/trade_widgets.dart';

class TradeRequestChatScreen extends ConsumerStatefulWidget {
  const TradeRequestChatScreen({required this.requestId, super.key});

  final String requestId;

  @override
  ConsumerState<TradeRequestChatScreen> createState() =>
      _TradeRequestChatScreenState();
}

class _TradeRequestChatScreenState
    extends ConsumerState<TradeRequestChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<StreamSubscription<void>> _subscriptions = [];
  Timer? _fallback;
  bool _sending = false;
  bool _uploading = false;
  bool _cancelling = false;
  String? _pendingAttachment;
  String? _pendingAttachmentName;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    final repository = ref.read(shareTradeRepositoryProvider);
    try {
      _subscriptions.add(
        repository
            .watchMessages(widget.requestId)
            .listen((_) => _refreshMessages(), onError: (_) {}),
      );
      _subscriptions.add(
        repository.watchRequests().listen(
          (_) => _refreshAll(),
          onError: (_) {},
        ),
      );
    } catch (_) {
      // Realtime is best-effort; the fallback timer below still refreshes.
    }
    _fallback = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _refreshAll();
    });
  }

  @override
  void dispose() {
    _fallback?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refreshMessages() {
    if (!mounted) return;
    ref.invalidate(tradeMessagesProvider(widget.requestId));
  }

  void _refreshAll() {
    if (!mounted) return;
    ref
      ..invalidate(tradeMessagesProvider(widget.requestId))
      ..invalidate(tradeRequestDetailProvider(widget.requestId))
      ..invalidate(myTradeRequestsProvider);
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = _scroll.position.maxScrollExtent;
      if (animate) {
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      } else {
        _scroll.jumpTo(target);
      }
    });
  }

  Future<void> _send() async {
    if (_sending || _uploading) return;
    final body = _text.text.trim();
    final attachment = _pendingAttachment;
    if (body.isEmpty && attachment == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.tradeMessageEmpty)));
      return;
    }
    setState(() => _sending = true);
    try {
      await ref
          .read(shareTradeRepositoryProvider)
          .sendMessage(
            widget.requestId,
            body: body,
            attachmentPath: attachment,
          );
      if (!mounted) return;
      _text.clear();
      setState(() {
        _pendingAttachment = null;
        _pendingAttachmentName = null;
        _sending = false;
      });
      _refreshAll();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(context, FailureMapper.from(error))),
        ),
      );
    }
  }

  Future<void> _pickProof() async {
    if (_uploading || _sending) return;
    final isTerminal = ref
        .read(tradeRequestDetailProvider(widget.requestId))
        .valueOrNull
        ?.isTerminal;
    if (isTerminal ?? false) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() => _uploading = true);
      final bytes = await picked.readAsBytes();
      await _uploadBytes(bytes, picked.name);
    } catch (error) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(context, FailureMapper.from(error))),
        ),
      );
    }
  }

  Future<void> _uploadBytes(Uint8List bytes, String fileName) async {
    try {
      final path = await ref
          .read(shareTradeRepositoryProvider)
          .uploadAttachment(
            requestId: widget.requestId,
            bytes: bytes,
            fileName: fileName,
          );
      if (!mounted) return;
      setState(() {
        _pendingAttachment = path;
        _pendingAttachmentName = fileName;
        _uploading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.tradeProofUploaded)));
      await _send();
    } catch (error) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(context, FailureMapper.from(error))),
        ),
      );
    }
  }

  Future<void> _cancelRequest() async {
    if (_cancelling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.tradeCancelConfirm),
        content: Text(context.l10n.tradeCancelConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm-cancel-request'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.tradeCancelRequest),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await ref
          .read(shareTradeRepositoryProvider)
          .cancelRequest(widget.requestId);
      if (!mounted) return;
      ref
        ..invalidate(tradeRequestDetailProvider(widget.requestId))
        ..invalidate(myTradeRequestsProvider)
        ..invalidate(tradeMessagesProvider(widget.requestId));
      setState(() => _cancelling = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.tradeCancelled)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failureMessage(context, FailureMapper.from(error))),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(tradeRequestDetailProvider(widget.requestId));
    final messagesAsync = ref.watch(tradeMessagesProvider(widget.requestId));
    final profile = ref.watch(profileProvider).valueOrNull;
    final isStaff = profile?.isStaff ?? false;
    ref.listen(tradeMessagesProvider(widget.requestId), (previous, next) {
      final count = next.valueOrNull?.items.length ?? 0;
      if (count != _lastMessageCount) {
        _lastMessageCount = count;
        _scrollToBottom();
      }
    });
    final detail = detailAsync.valueOrNull;
    final messages = messagesAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.headerGradient),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.tradeChatTitle),
            if (detail != null)
              Text(
                [
                  tradeTypeLabel(context, detail.type),
                  context.l10n.shareCount(detail.sharesRequested),
                  if (isStaff && (detail.memberName ?? '').isNotEmpty)
                    detail.memberName!,
                ].join(' · '),
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.l10n.refresh,
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BrandedPageBackground(
        child: SafeArea(
          child: detailAsync.when(
            data: (request) => Column(
              children: [
                _StatusBanner(request: request),
                Expanded(
                  child: messagesAsync.when(
                    skipLoadingOnRefresh: true,
                    data: (list) {
                      final items = list.items;
                      if (items.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              context.l10n.tradeNoMessages,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        );
                      }
                      final grouped = _groupMessages(items);
                      return ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                        itemCount: grouped.length,
                        itemBuilder: (context, index) => _MessageBubble(
                          message: grouped[index],
                          own: grouped[index].senderId == profile?.id,
                          isStaffViewer: isStaff,
                        ),
                      );
                    },
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          ShimmerBox(height: 64),
                          SizedBox(height: 8),
                          ShimmerBox(height: 48),
                        ],
                      ),
                    ),
                    error: (error, _) => AppErrorView(
                      error: error,
                      onRetry: () => ref.invalidate(
                        tradeMessagesProvider(widget.requestId),
                      ),
                    ),
                  ),
                ),
                if (detail != null && detail.isTerminal)
                  _ClosedBar(request: detail)
                else
                  _Composer(
                    textController: _text,
                    busy: _sending || _uploading,
                    uploading: _uploading,
                    pendingName: _pendingAttachmentName,
                    onSend: _send,
                    onAttach: _pickProof,
                    onClearAttachment: () => setState(() {
                      _pendingAttachment = null;
                      _pendingAttachmentName = null;
                    }),
                  ),
                if (request.status == TradeStatus.open && !isStaff)
                  _MemberActions(
                    cancelling: _cancelling,
                    onCancel: _cancelRequest,
                  ),
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  ShimmerBox(height: 64),
                  SizedBox(height: 12),
                  ShimmerBox(height: 220),
                ],
              ),
            ),
            error: (error, _) => AppErrorView(
              error: error,
              onRetry: () =>
                  ref.invalidate(tradeRequestDetailProvider(widget.requestId)),
            ),
          ),
        ),
      ),
    );
  }

  List<TradeMessage> _groupMessages(List<TradeMessage> items) {
    // System messages include their own timestamps; keep chronological order.
    return List<TradeMessage>.from(items);
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.request});

  final TradeRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (text, color, icon) = switch (request.status) {
      TradeStatus.open => (
        l10n.tradeStatusOpenBanner,
        AppColors.darkGold,
        Icons.hourglass_top,
      ),
      TradeStatus.inReview => (
        l10n.tradeStatusInReviewBanner,
        AppColors.navyLight,
        Icons.visibility_outlined,
      ),
      TradeStatus.approved => (
        l10n.tradeStatusApproved,
        AppColors.success,
        Icons.check_circle_outline,
      ),
      TradeStatus.completed => (
        l10n.tradeStatusCompletedBanner,
        AppColors.success,
        Icons.check_circle,
      ),
      TradeStatus.rejected => (
        request.rejectionReason != null &&
                request.rejectionReason!.trim().isNotEmpty
            ? l10n.tradeRejectionReason(request.rejectionReason!)
            : l10n.tradeStatusRejectedBanner,
        AppColors.alert,
        Icons.cancel_outlined,
      ),
      TradeStatus.cancelled => (
        l10n.tradeStatusCancelledBanner,
        AppColors.slate,
        Icons.block,
      ),
      TradeStatus.unknown => (
        l10n.tradeStatusUnknown,
        AppColors.slate,
        Icons.help_outline,
      ),
    };
    final price = request.finalPrice;
    final amount = request.finalAmount;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(color: color.withValues(alpha: 0.25)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TradeStatusChip(status: request.status),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                '${tradeTypeLabel(context, request.type)} · '
                '${l10n.shareCount(request.sharesRequested)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (price != null)
                Text(
                  '${l10n.tradeFinalPrice}: ${Money.formatEtb(price)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (amount != null)
                Text(
                  '${l10n.tradeFinalAmount}: ${Money.formatEtb(amount)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if ((request.paymentReference ?? '').isNotEmpty)
                Text(
                  '${l10n.tradePaymentReference}: ${request.paymentReference}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (request.assignedName != null &&
                  request.assignedName!.isNotEmpty)
                Text(
                  '${l10n.tradeStaff}: ${request.assignedName}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          if (request.status == TradeStatus.completed &&
              (request.receiptNumber ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('chat-view-receipt'),
                onPressed: () =>
                    context.push('/market/requests/${request.id}/receipt'),
                icon: const Icon(Icons.receipt_long, size: 16),
                label: Text(l10n.tradeViewReceipt),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.own,
    required this.isStaffViewer,
  });

  final TradeMessage message;
  final bool own;
  final bool isStaffViewer;

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  message.body,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (message.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    AddisTime.formatShort(message.createdAt!),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.slate,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    final isStaff = message.isStaff;
    final bubbleColor = own
        ? AppColors.navy
        : isStaff
        ? const Color(0xFFFFF5DD)
        : AppColors.white;
    final textColor = own ? Colors.white : AppColors.ink;
    final label = isStaff
        ? (message.senderName ?? context.l10n.tradeStaff)
        : (message.senderName ?? context.l10n.tradeMember);
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(own ? 14 : 3),
            bottomRight: Radius.circular(own ? 3 : 14),
          ),
          border: own ? null : Border.all(color: const Color(0xFFE1E7F2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!own)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isStaff ? AppColors.darkGold : AppColors.navy,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (message.body.trim().isNotEmpty)
              Text(
                message.body,
                style: TextStyle(color: textColor, fontSize: 13, height: 1.3),
              ),
            if (message.hasAttachment) ...[
              if (message.body.trim().isNotEmpty) const SizedBox(height: 6),
              _AttachmentView(path: message.attachmentPath!),
            ],
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.createdAt == null
                      ? ''
                      : AddisTime.formatShort(message.createdAt!),
                  style: TextStyle(
                    color: own ? Colors.white60 : AppColors.slate,
                    fontSize: 9,
                  ),
                ),
                if (own && !isStaffViewer) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.readAt == null ? Icons.done : Icons.done_all,
                    size: 12,
                    color: message.readAt == null
                        ? Colors.white54
                        : const Color(0xFF8FE3C0),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentView extends ConsumerWidget {
  const _AttachmentView({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String?>(
      future: ref.read(shareTradeRepositoryProvider).attachmentSignedUrl(path),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Container(
            width: 160,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.tint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final url = snapshot.data;
        if (url == null || url.isEmpty) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.broken_image_outlined, size: 15),
              const SizedBox(width: 4),
              Text(
                context.l10n.tradeAttachmentUnavailable,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          );
        }
        return GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (context) => Dialog(
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  errorBuilder: (context, error, stackTrace) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(context.l10n.tradeAttachmentPreviewFailed),
                  ),
                ),
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              width: 170,
              height: 120,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 170,
                height: 80,
                alignment: Alignment.center,
                color: AppColors.tint,
                child: Text(
                  context.l10n.tradeAttachmentPreviewFailed,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.textController,
    required this.busy,
    required this.uploading,
    required this.pendingName,
    required this.onSend,
    required this.onAttach,
    required this.onClearAttachment,
  });

  final TextEditingController textController;
  final bool busy;
  final bool uploading;
  final String? pendingName;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onClearAttachment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: Color(0xFFE1E7F2))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pendingName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.image_outlined,
                    size: 16,
                    color: AppColors.navy,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pendingName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: busy ? null : onClearAttachment,
                    icon: const Icon(Icons.close, size: 16),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                key: const Key('chat-attach-button'),
                tooltip: context.l10n.tradeAttachProof,
                onPressed: busy ? null : onAttach,
                icon: uploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.attach_file),
              ),
              Expanded(
                child: TextField(
                  key: const Key('chat-message-input'),
                  controller: textController,
                  enabled: !busy,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: context.l10n.tradeMessageHint,
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.tint,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                key: const Key('chat-send-button'),
                tooltip: context.l10n.tradeSendMessage,
                onPressed: busy ? null : onSend,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.navyDeep,
                ),
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.navyDeep,
                        ),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClosedBar extends StatelessWidget {
  const _ClosedBar({required this.request});

  final TradeRequest request;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: Color(0xFFE1E7F2))),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 16, color: AppColors.slate),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.tradeRequestClosed,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (request.status == TradeStatus.completed)
            TextButton(
              onPressed: () =>
                  context.push('/market/requests/${request.id}/receipt'),
              child: Text(context.l10n.tradeViewReceipt),
            ),
        ],
      ),
    );
  }
}

class _MemberActions extends StatelessWidget {
  const _MemberActions({required this.cancelling, required this.onCancel});

  final bool cancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      color: AppColors.white,
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('chat-cancel-request'),
          onPressed: cancelling ? null : onCancel,
          style: TextButton.styleFrom(foregroundColor: AppColors.alert),
          icon: cancelling
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cancel_outlined, size: 17),
          label: Text(context.l10n.tradeCancelRequest),
        ),
      ),
    );
  }
}
