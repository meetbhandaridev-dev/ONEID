import 'package:flutter/material.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSecondary;
  final Widget? icon;

  const CustomButton({
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isSecondary = false,
    this.icon,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Apple Style Buttons: Solid System Blue or Solid Black (filled styles)
    final primaryBg = isDark ? AppColors.primary : AppColors.primaryDark;
    final secondaryBg = isDark ? AppColors.darkSurface : AppColors.surface;

    final bg = isSecondary ? secondaryBg : primaryBg;
    final textColor = isSecondary 
        ? (isDark ? Colors.white : AppColors.textPrimary) 
        : Colors.white;

    final disabled = onPressed == null || isLoading;

    return SizedBox(
      width: double.infinity,
      height: 52, // Standard iOS button height
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: textColor,
          disabledBackgroundColor: isDark ? Colors.white10 : Colors.black12,
          disabledForegroundColor: isDark ? Colors.white30 : Colors.black38,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), // Apple default corner radius
            side: isSecondary && !isDark
                ? const BorderSide(color: AppColors.border, width: 1.2)
                : BorderSide.none,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
        onPressed: disabled ? null : onPressed,
        child: isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  valueColor: AlwaysStoppedAnimation<Color>(textColor),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    icon!,
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    text,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: disabled 
                          ? (isDark ? Colors.white30 : Colors.black38) 
                          : textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      letterSpacing: -0.2, // SF Pro style tighter letter spacing
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
