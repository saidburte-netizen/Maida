import 'package:flutter/material.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';

class BrandPageBackground extends StatelessWidget {
  const BrandPageBackground({
    required this.child,
    this.headerHeight = 220,
    super.key,
  });

  final Widget child;
  final double headerHeight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: AppColors.tint),
        Container(
          height: headerHeight,
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        child,
      ],
    );
  }
}
