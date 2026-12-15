import 'package:flutter/material.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';
import 'package:maida_sacco/features/share_state/domain/share_pricing.dart';

class PriceChangeIndicator extends StatelessWidget {
  const PriceChangeIndicator({super.key, required this.change});

  final PriceChange? change;

  @override
  Widget build(BuildContext context) {
    final value = change;
    if (value == null || value.isUnchanged) return const SizedBox.shrink();
    final color = value.isUp ? AppColors.success : AppColors.alert;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          value.isUp ? Icons.arrow_upward : Icons.arrow_downward,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          value.label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
