import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

/// Consistent translucent surface card used across all Namaz Reminder screens.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final bool highlightGold;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.onTap,
    this.highlightGold = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        color ??
        (isDark
            ? AppColors.darkCard.withValues(alpha: 0.88)
            : Colors.white.withValues(alpha: 0.92));
    final borderColor = highlightGold
        ? AppColors.champagneGold.withValues(alpha: 0.75)
        : isDark
        ? AppColors.champagneGold.withValues(alpha: 0.18)
        : const Color(0xFFE0D9C8);

    final container = Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: borderColor, width: highlightGold ? 1.4 : 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.midnightTeal.withValues(
              alpha: isDark ? 0.24 : 0.06,
            ),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) return container;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: onTap,
        child: container,
      ),
    );
  }
}
