import 'package:flutter/material.dart';

import 'package:maida_sacco/core/theme/app_colors.dart';

class BrandedPageBackground extends StatelessWidget {
  const BrandedPageBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.tint)),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 220,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.navyDeep, AppColors.navy, AppColors.tint],
                stops: const [0, 0.34, 1],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
