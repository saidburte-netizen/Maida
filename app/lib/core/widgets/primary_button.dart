import 'package:flutter/material.dart';
import 'package:maida_sacco/core/theme/app_colors.dart';

enum PrimaryButtonTone { primary, accent }

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.tone = PrimaryButtonTone.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final PrimaryButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final style = tone == PrimaryButtonTone.accent
        ? ElevatedButton.styleFrom(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.navy,
          )
        : null;
    return ElevatedButton(
      onPressed: busy ? null : onPressed,
      style: style,
      child: busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}
