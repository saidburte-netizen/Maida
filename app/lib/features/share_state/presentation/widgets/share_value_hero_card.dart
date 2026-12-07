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
    final targetCents = int.parse(
      Money.parse(
        state.currentShareValue,
      ).toStringAsFixed(2).replaceAll('.', ''),
    );
    final badgeText = isOffline
        ? context.l10n.offlineStale(asOf)
        : isStale
        ? context.l10n.staleBadge(asOf)
        : context.l10n.updatedJustNow;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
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
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: AppColors.white),
                    ),
                  ),
                  IconButton(
                    onPressed: onRefresh,
                    tooltip: context.l10n.refresh,
                    color: AppColors.white,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: targetCents),
                duration: const Duration(milliseconds: 700),
                builder: (context, cents, child) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Money.formatEtb(_amountFromCents(cents)),
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: AppColors.white,
                      fontSize: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.asOf(asOf),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.white),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeText,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.navyDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _amountFromCents(int cents) {
    final amount = cents.abs();
    final sign = cents < 0 ? '-' : '';
    return '$sign${amount ~/ 100}.${(amount % 100).toString().padLeft(2, '0')}';
  }
}
