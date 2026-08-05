import 'package:flutter/material.dart';

/// Centralized color palette for the ONEID application.
/// Curated Apple Human Interface theme (human-oriented).
final class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Brand Colors (Apple System Blue & Neutral Dark)
  // ---------------------------------------------------------------------------

  static const Color primary = Color(0xFF007AFF); // Apple System Blue (Light)
  static const Color primaryDark = Color(0xFF000000); // Solid Black
  static const Color secondary = Color(0xFF0A84FF); // Apple System Blue (Dark)

  // ---------------------------------------------------------------------------
  // Background
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFFFFFFF); // Pure System White
  static const Color surface = Color(0xFFF2F2F7); // iOS Grouped Surface Gray

  static const Color darkBackground = Color(0xFF000000); // iOS Pure Dark Black
  static const Color darkSurface = Color(0xFF1C1C1E); // iOS Dark Card gray

  // ---------------------------------------------------------------------------
  // Text
  // ---------------------------------------------------------------------------

  static const Color textPrimary = Color(0xFF000000); // Standard Black
  static const Color textSecondary = Color(0xFF8E8E93); // System Gray Neutral
  static const Color textLight = Color(0xFFFFFFFF); // White

  // ---------------------------------------------------------------------------
  // Status Colors
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF34C759); // Apple Green
  static const Color warning = Color(0xFFFF9500); // Apple Orange
  static const Color error = Color(0xFFFF3B30); // Apple Red
  static const Color info = Color(0xFF007AFF); // Apple Blue

  // ---------------------------------------------------------------------------
  // Border & Divider
  // ---------------------------------------------------------------------------

  static const Color border = Color(0xFFC7C7CC); // Apple Border Gray
  static const Color divider = Color(0xFFE5E5EA); // System Gray 5

  // ---------------------------------------------------------------------------
  // Disabled
  // ---------------------------------------------------------------------------

  static const Color disabled = Color(0xFFD1D1D6); // System Gray 4

  // ---------------------------------------------------------------------------
  // Document Categories
  // ---------------------------------------------------------------------------

  static const Color identity = Color(0xFF5856D6); // Apple Purple
  static const Color finance = Color(0xFF34C759); // Apple Green
  static const Color education = Color(0xFFFF9500); // Apple Orange
  static const Color health = Color(0xFFFF2D55); // Apple Pink
  static const Color travel = Color(0xFF30B0C7); // Apple Teal
}
