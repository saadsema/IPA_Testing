import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Centralized spacing scale.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Centralized corner radius scale.
class AppRadii {
  AppRadii._();

  static const double sm = 10;
  static const double button = 14;
  static const double card = 18;
  static const double hero = 22;
  static const double sheet = 24;
}

/// Centralized typography helpers: PlusJakartaSans UI, CormorantGaramond editorial, Amiri Arabic.
class AppTypography {
  AppTypography._();

  static const String uiFont = 'PlusJakartaSans';
  static const String editorialFont = 'CormorantGaramond';
  static const String arabicFont = 'Amiri';

  static TextStyle editorialDisplay({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: editorialFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: -0.3,
      height: 1.15,
      color: color,
    );
  }

  static TextStyle arabic({
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: arabicFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.85,
      color: color,
    );
  }

  static TextStyle tabularTime({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: uiFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color,
    );
  }

  static TextStyle heroCountdown() {
    return const TextStyle(
      fontFamily: uiFont,
      fontSize: 40,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
      color: AppColors.lightIvoryText,
      fontFeatures: [FontFeature.tabularFigures()],
    );
  }
}
