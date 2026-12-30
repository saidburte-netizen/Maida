import 'package:flutter/material.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_trade/domain/share_trade_models.dart';

class HoldingStrip extends StatelessWidget {
  const HoldingStrip({
    required this.holding,
    this.dark = false,
    this.onTap,
    super.key,
  });

  final ShareHoldingSummary holding;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = dark ? Colors.white : AppColors.ink;
    final muted = dark ? Colors.white60 : AppColors.slate;
    final cardColor = dark ? const Color(0xFF0A2458) : AppColors.white;
    final avg = holding.averageBuyPrice;
    Widget cell(String label, String value, {Color? color}) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: muted, fontSize: 11),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color ?? textColor,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: dark ? const Color(0x22FFFFFF) : const Color(0xFFE3E9F5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.savings_outlined,
                    size: 16,
                    color: dark ? AppColors.gold : AppColors.navy,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    context.l10n.holdingStripTitle,
                    style: TextStyle(
                      color: dark ? AppColors.gold : AppColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  cell(context.l10n.holdingShares, '${holding.shares}'),
                  cell(
                    context.l10n.holdingValue,
                    Money.formatEtb(holding.currentValue),
                  ),
                  cell(
                    context.l10n.holdingAvgBuy,
                    avg == null ? '—' : Money.formatEtb(avg),
                    color: dark ? const Color(0xFFFFD166) : AppColors.darkGold,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
