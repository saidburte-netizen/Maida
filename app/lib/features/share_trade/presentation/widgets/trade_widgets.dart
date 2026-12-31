import 'package:flutter/material.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';

Color tradeStatusColor(TradeStatus status) {
  return switch (status) {
    TradeStatus.open => AppColors.darkGold,
    TradeStatus.inReview => AppColors.navyLight,
    TradeStatus.approved => AppColors.navy,
    TradeStatus.completed => AppColors.success,
    TradeStatus.rejected => AppColors.alert,
    TradeStatus.cancelled => AppColors.slate,
    TradeStatus.unknown => AppColors.slate,
  };
}

String tradeStatusLabel(BuildContext context, TradeStatus status) {
  final l10n = context.l10n;
  return switch (status) {
    TradeStatus.open => l10n.tradeStatusOpen,
    TradeStatus.inReview => l10n.tradeStatusInReview,
    TradeStatus.approved => l10n.tradeStatusApproved,
    TradeStatus.completed => l10n.tradeStatusCompleted,
    TradeStatus.rejected => l10n.tradeStatusRejected,
    TradeStatus.cancelled => l10n.tradeStatusCancelled,
    TradeStatus.unknown => l10n.tradeStatusUnknown,
  };
}

String tradeTypeLabel(BuildContext context, TradeType type) {
  final l10n = context.l10n;
  return type == TradeType.buy ? l10n.tradeTypeBuy : l10n.tradeTypeSell;
}

class TradeStatusChip extends StatelessWidget {
  const TradeStatusChip({required this.status, super.key});

  final TradeStatus status;

  @override
  Widget build(BuildContext context) {
    final color = tradeStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        tradeStatusLabel(context, status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class TradeTypeBadge extends StatelessWidget {
  const TradeTypeBadge({required this.type, this.dark = false, super.key});

  final TradeType type;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final buy = type == TradeType.buy;
    final color = buy ? AppColors.success : AppColors.alert;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.3 : 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tradeTypeLabel(context, type),
        style: TextStyle(
          color: dark ? Colors.white : color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class TradeUnreadBadge extends StatelessWidget {
  const TradeUnreadBadge({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.gold,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: AppColors.navyDeep,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class TradeRequestCard extends StatelessWidget {
  const TradeRequestCard({
    required this.request,
    this.onTap,
    this.showMember = false,
    this.showAmount = true,
    this.trailing,
    this.actions = const [],
    this.dark = false,
    super.key,
  });

  final TradeRequest request;
  final VoidCallback? onTap;
  final bool showMember;
  final bool showAmount;
  final Widget? trailing;
  final List<Widget> actions;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final textColor = dark ? Colors.white : AppColors.ink;
    final muted = dark ? Colors.white60 : AppColors.slate;
    final price = request.finalPrice;
    final title = [
      if (showMember && (request.memberName ?? '').isNotEmpty)
        request.memberName!,
      '${tradeTypeLabel(context, request.type)} · ${context.l10n.shareCount(request.sharesRequested)}',
    ].join(' — ');
    return Card(
      color: dark ? const Color(0xFF0A2458) : null,
      shape: dark
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0x22FFFFFF)),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TradeTypeBadge(type: request.type, dark: dark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    trailing!,
                  ] else if (request.unreadCount > 0) ...[
                    const SizedBox(width: 6),
                    TradeUnreadBadge(count: request.unreadCount),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TradeStatusChip(status: request.status),
                  if (price != null)
                    Text(
                      '${context.l10n.tradeFinalPrice}: '
                      '${Money.formatEtb(price)}',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  if (showAmount && request.finalAmount != null)
                    Text(
                      Money.formatEtb(request.finalAmount!),
                      style: TextStyle(
                        color: textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              if (request.memberNo != null || request.createdAt != null) ...[
                const SizedBox(height: 6),
                Text(
                  [
                    if (showMember && (request.memberNo ?? '').isNotEmpty)
                      request.memberNo!,
                    if (request.createdAt != null)
                      AddisTime.format(request.createdAt!),
                  ].join(' · '),
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
              if (request.assignedName != null &&
                  request.assignedName!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${context.l10n.tradeStaff}: ${request.assignedName}',
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
              if (request.rejectionReason != null &&
                  request.rejectionReason!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  context.l10n.tradeRejectionReason(request.rejectionReason!),
                  style: const TextStyle(color: AppColors.alert, fontSize: 12),
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class InfoIcon extends StatelessWidget {
  const InfoIcon({
    required this.message,
    this.color = Colors.white70,
    super.key,
  });

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 6),
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      decoration: BoxDecoration(
        color: AppColors.navyDeep,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Icon(Icons.info_outline, size: 16, color: color),
    );
  }
}
