import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Minimal Islamic architectural arch & dawn horizon logo for Namaz Reminder.
class AiyaLogo extends StatelessWidget {
  final double size;
  final bool showBorder;

  const AiyaLogo({super.key, this.size = 72, this.showBorder = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.midnightTeal,
        borderRadius: BorderRadius.circular(size * 0.26),
        border: showBorder
            ? Border.all(
                color: AppColors.champagneGold.withValues(alpha: 0.65),
                width: 1.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: AppColors.midnightTeal.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset('assets/icons/app_icon_master.png', fit: BoxFit.cover),
    );
  }
}
