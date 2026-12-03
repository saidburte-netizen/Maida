import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../domain/share_state.dart';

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
    final asOf = DateFormat('dd MMM yyyy, HH:mm', 'en').format(state.asOf.toLocal());
    final badgeText = isOffline || isStale
        ? 'Offline/stale: showing saved value from $asOf'
        : 'Updated just now';
    final badgeColor = isOffline || isStale ? AppColors.darkGold : AppColors.success;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current share value', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              Money.formatEtb(state.currentShareValue),
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: AppColors.navy,
                    fontSize: 36,
                  ),
            ),
            const SizedBox(height: 8),
            Text('As of $asOf (Addis time)', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: badgeColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(badgeText, style: TextStyle(color: badgeColor, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
