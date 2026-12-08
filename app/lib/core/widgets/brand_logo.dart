import 'package:flutter/material.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({this.size = 96, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold, width: size * 0.045),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Image.asset('assets/branding/maida_logo.png', fit: BoxFit.contain),
    );
  }
}
