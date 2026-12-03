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
    final badgeColor = isOffline || isStale
        ? AppColors.darkGold
        : AppColors.success;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.currentShareValue,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Money.formatEtb(state.currentShareValue),
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  color: AppColors.navy,
                  fontSize: 36,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.asOf(asOf),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badgeText,
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.refresh),
            ),
          ],
        ),
      ),
    );
  }
}
