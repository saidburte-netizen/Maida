import 'package:flutter/material.dart';

import 'package:maida_sacco/core/l10n/l10n.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_state/domain/share_state.dart';

class ShareValueHeroCard extends StatelessWidget {
  const ShareValueHeroCard({
    required this.state,
    required this.isStale,
    required this.isOffline,
    required this.onRefresh,
    super.key,
  });

  final ShareState state;
  final bool isStale;
  final bool isOffline;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final asOf = AddisTime.format(state.asOf);
    final badgeText = isOffline
        ? context.l10n.offlineStale(asOf)
        : isStale
        ? context.l10n.staleBadge(asOf)
        : context.l10n.updatedJustNow;
    final badgeColor = isOffline || isStale ? AppColors.gold : AppColors.gold;
    final value = Money.parse(state.currentShareValue).toDouble();

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.currentShareValue,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.88),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onRefresh,
                  tooltip: context.l10n.refresh,
                  icon: const Icon(Icons.refresh, color: AppColors.white),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: value),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, animated, _) {
                final text = Money.formatEtb(animated.toStringAsFixed(2));
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: AppColors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Text(
              context.l10n.asOf(asOf),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
