import 'package:flutter/material.dart';

class ResponsiveHelper {
  final BuildContext context;
  ResponsiveHelper(this.context);

  double get screenWidth => MediaQuery.of(context).size.width;
  double get screenHeight => MediaQuery.of(context).size.height;

  /// Clamps the value between min and max based on screen width scaling factor
  double scaleWidth(double baseSize, {double min = 1.0, double max = 1000.0}) {
    // Standard phone screen width reference is 375
    final double scaled = baseSize * (screenWidth / 375.0);
    return scaled.clamp(min, max);
  }

  /// Clamps the value between min and max based on screen height scaling factor
  double scaleHeight(double baseSize, {double min = 1.0, double max = 2000.0}) {
    // Standard phone screen height reference is 812
    final double scaled = baseSize * (screenHeight / 812.0);
    return scaled.clamp(min, max);
  }

  /// Get responsive font size
  double scaleText(double baseSize, {double min = 8.0, double max = 72.0}) {
    final double scale = screenWidth < 360 ? 0.85 : (screenWidth > 600 ? 1.25 : 1.0);
    final double scaled = baseSize * scale;
    return scaled.clamp(min, max);
  }
}
