import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/app/app_config.dart';
import 'package:namaz_reminder/app/theme/app_theme.dart';
import 'package:namaz_reminder/features/about/about_screen.dart';
import 'package:namaz_reminder/features/onboarding/splash_screen.dart';

void main() {
  testWidgets(
    'SplashScreen renders branding and MotaTaiwad Youth attribution',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const SplashScreen()),
      );

      expect(find.text(AppConfig.appName), findsOneWidget);
      expect(find.text(AppConfig.attribution), findsOneWidget);
    },
  );

  testWidgets('AboutScreen displays required organization and contact info', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const AboutScreen()),
    );

    expect(find.text(AppConfig.appName), findsNWidgets(2));
    expect(find.text(AppConfig.attribution), findsOneWidget);
    expect(find.text(AppConfig.developerEmail), findsOneWidget);
    expect(find.text(AppConfig.emailPurpose), findsOneWidget);
  });
}
