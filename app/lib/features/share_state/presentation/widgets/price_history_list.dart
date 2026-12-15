import 'package:flutter/material.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/core/utils/addis_time.dart';
import 'package:maida_sacco/core/utils/money.dart';
import 'package:maida_sacco/features/share_state/domain/share_price_history.dart';

class PriceHistoryList extends StatelessWidget {
  const PriceHistoryList({super.key, required this.points});

  final List<SharePricePoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('No price changes recorded yet')),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: points.length,
      itemBuilder: (context, index) {
        final point = points[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.tint,
              child: const Icon(Icons.price_change, color: AppColors.navy),
            ),
            title: Text(Money.formatEtb(point.price)),
            subtitle: Text(
              '${AddisTime.format(point.at)} · ${point.basis}'
              '${point.reason == null ? '' : ' · ${point.reason}'}',
            ),
            trailing: Text(
              '${point.soldShares} sold',
              style: const TextStyle(color: AppColors.slate, fontSize: 12),
            ),
          ),
        );
      },
    );
  }
}
