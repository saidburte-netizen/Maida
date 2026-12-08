import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF042A6B);
  static const navyDeep = Color(0xFF031E4F);
  static const navyLight = Color(0xFF1A4AA0);
  static const gold = Color(0xFFF4A800);
  static const darkGold = Color(0xFFC37F04);
  static const tint = Color(0xFFEEF2FA);
  static const ink = Color(0xFF1B2433);
  static const slate = Color(0xFF5C6B85);
  static const success = Color(0xFF2E7D4F);
  static const alert = Color(0xFFB4432F);
  static const white = Color(0xFFFFFFFF);

  static const headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navyDeep, navy],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyDeep, navy, navyLight],
  );
}
