import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Typography. Body text starts at 16-18 sp for readability and still
/// scales with the phone's font-size setting.
class AppTextStyles {
  AppTextStyles._();

  static const TextTheme textTheme = TextTheme(
    headlineLarge: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 1.25,
    ),
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 18,
      color: AppColors.textPrimary,
      height: 1.4,
    ),
    bodyMedium: TextStyle(
      fontSize: 16,
      color: AppColors.textSecondary,
      height: 1.4,
    ),
    labelLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
  );

  /// Same sizes as [textTheme], with light text for the dark theme.
  static TextTheme get darkTextTheme {
    final t = textTheme.apply(
      bodyColor: AppColors.darkText,
      displayColor: AppColors.darkText,
    );
    return t.copyWith(
      bodyMedium: t.bodyMedium?.copyWith(color: AppColors.darkTextSecondary),
    );
  }
}

