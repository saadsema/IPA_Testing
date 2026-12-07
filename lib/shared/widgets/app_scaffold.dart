import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Unified scaffold with subtle architectural top veil and consistent SafeArea handling.
class AppScaffold extends StatelessWidget {
  final String? title;
  final List<Widget>? actions;
  final Widget body;
  final String? backgroundAsset;
  final Widget? floatingActionButton;

  const AppScaffold({
    super.key,
    this.title,
    this.actions,
    required this.body,
    this.backgroundAsset,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      extendBodyBehindAppBar: backgroundAsset != null,
      appBar: title != null
          ? AppBar(title: Text(title!), actions: actions)
          : null,
      floatingActionButton: floatingActionButton,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (backgroundAsset != null) ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 290,
              child: Image.asset(
                backgroundAsset!,
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? [
                            AppColors.midnightTeal.withValues(alpha: 0.72),
                            AppColors.midnightTeal.withValues(alpha: 0.94),
                            baseBg,
                          ]
                        : [
                            AppColors.warmIvory.withValues(alpha: 0.76),
                            AppColors.warmIvory.withValues(alpha: 0.94),
                            baseBg,
                          ],
                    stops: const [0.0, 0.25, 0.42],
                  ),
                ),
              ),
            ),
          ],
          SafeArea(child: body),
        ],
      ),
    );
  }
}
