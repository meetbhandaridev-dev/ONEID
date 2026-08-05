import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

final class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.textLight,
        secondary: AppColors.secondary,
        onSecondary: AppColors.textLight,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
        onError: AppColors.textLight,
      ),
      textTheme: TextTheme(
        displayLarge: AppTextStyles.displayLarge.copyWith(color: AppColors.textPrimary),
        headlineLarge: AppTextStyles.headlineLarge.copyWith(color: AppColors.textPrimary),
        headlineMedium: AppTextStyles.headlineMedium.copyWith(color: AppColors.textPrimary),
        titleLarge: AppTextStyles.titleLarge.copyWith(color: AppColors.textPrimary),
        titleMedium: AppTextStyles.titleMedium.copyWith(color: AppColors.textPrimary),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(color: AppColors.textPrimary),
        bodyMedium: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        bodySmall: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
        labelLarge: AppTextStyles.labelLarge.copyWith(color: AppColors.textPrimary),
        labelMedium: AppTextStyles.labelMedium.copyWith(color: AppColors.textSecondary),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.textLight,
        secondary: AppColors.secondary,
        onSecondary: AppColors.textLight,
        surface: AppColors.darkSurface,
        onSurface: AppColors.textLight,
        error: AppColors.error,
        onError: AppColors.textLight,
      ),
      textTheme: TextTheme(
        displayLarge: AppTextStyles.displayLarge.copyWith(color: AppColors.textLight),
        headlineLarge: AppTextStyles.headlineLarge.copyWith(color: AppColors.textLight),
        headlineMedium: AppTextStyles.headlineMedium.copyWith(color: AppColors.textLight),
        titleLarge: AppTextStyles.titleLarge.copyWith(color: AppColors.textLight),
        titleMedium: AppTextStyles.titleMedium.copyWith(color: AppColors.textLight),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(color: AppColors.textLight),
        bodyMedium: AppTextStyles.bodyMedium.copyWith(color: const Color(0xFF94A3B8)),
        bodySmall: AppTextStyles.bodySmall.copyWith(color: const Color(0xFF94A3B8)),
        labelLarge: AppTextStyles.labelLarge.copyWith(color: AppColors.textLight),
        labelMedium: AppTextStyles.labelMedium.copyWith(color: const Color(0xFF94A3B8)),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkSurface,
        thickness: 1,
      ),
    );
  }
}
