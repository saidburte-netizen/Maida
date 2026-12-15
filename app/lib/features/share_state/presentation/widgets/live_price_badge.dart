import 'package:flutter/material.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';

class LivePriceBadge extends StatelessWidget {
  const LivePriceBadge({super.key, required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) {
    if (!live) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.gold,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'LIVE',
        style: TextStyle(
          color: AppColors.navyDeep,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
