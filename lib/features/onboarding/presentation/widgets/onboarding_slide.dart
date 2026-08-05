import 'package:flutter/material.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';

class OnboardingSlide extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;

  const OnboardingSlide({
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // High-fidelity overlapping frosted glass card layers
              SizedBox(
                height: (height * 0.46).clamp(200.0, 340.0),
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Back glowing accent blur
                    Positioned(
                      top: 40,
                      child: Container(
                        width: size.width * 0.5,
                        height: size.width * 0.5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accentColor.withValues(alpha: isDark ? 0.25 : 0.15),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: isDark ? 0.35 : 0.2),
                              blurRadius: 64,
                              spreadRadius: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Back card (slightly rotated/tilted)
                    Positioned(
                      top: 15,
                      bottom: 15,
                      left: 20,
                      right: 20,
                      child: Transform.rotate(
                        angle: -0.04,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark 
                                ? AppColors.darkSurface.withValues(alpha: 0.3) 
                                : Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.4),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Front main glassmorphic card
                    Positioned(
                      top: 25,
                      bottom: 25,
                      left: 10,
                      right: 10,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark 
                              ? AppColors.darkSurface.withValues(alpha: 0.55) 
                              : Colors.white.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: isDark ? 0.15 : 0.6),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  accentColor,
                                  accentColor.withValues(alpha: 0.7),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.4),
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              icon,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: height * 0.05),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 30,
                  letterSpacing: -0.8,
                ),
              ),
              SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
