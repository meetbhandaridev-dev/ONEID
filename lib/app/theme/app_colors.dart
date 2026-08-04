import 'package:flutter/material.dart';

/// Centralized color palette for the ONEID application.
/// Do not use hardcoded colors anywhere else in the app.
final class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Brand Colors
  // ---------------------------------------------------------------------------

  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color secondary = Color(0xFF0EA5E9);

  // ---------------------------------------------------------------------------
  // Background
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;

  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);

  // ---------------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------------

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textLight = Colors.white;

  // ---------------------------------------------------------------------------
  // Status Colors
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // ---------------------------------------------------------------------------
  // Border & Divider
  // ---------------------------------------------------------------------------

  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFD1D5DB);

  // ---------------------------------------------------------------------------
  // Disabled
  // ---------------------------------------------------------------------------

  static const Color disabled = Color(0xFF9CA3AF);

  // ---------------------------------------------------------------------------
  // Document Categories
  // ---------------------------------------------------------------------------

  static const Color identity = Color(0xFF6366F1);
  static const Color finance = Color(0xFF10B981);
  static const Color education = Color(0xFFF97316);
  static const Color health = Color(0xFFEC4899);
  static const Color travel = Color(0xFF06B6D4);
}
