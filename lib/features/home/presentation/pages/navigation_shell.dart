import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/theme/app_colors.dart';

class NavigationShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const NavigationShell({
    required this.navigationShell,
    super.key,
  });

  void _onBranchSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final fillCol = isDark 
        ? AppColors.darkSurface.withValues(alpha: 0.85) 
        : Colors.white.withValues(alpha: 0.9);

    final borderCol = isDark 
        ? Colors.white.withValues(alpha: 0.08) 
        : const Color(0xFFE2E8F0);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: fillCol,
          border: Border(
            top: BorderSide(color: borderCol, width: 1.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  icon: Icons.dashboard_rounded,
                  label: "Home",
                  theme: theme,
                ),
                _buildNavItem(
                  index: 1,
                  icon: Icons.folder_shared_rounded,
                  label: "Vault",
                  theme: theme,
                ),
                _buildNavItem(
                  index: 2,
                  icon: Icons.qr_code_scanner_rounded,
                  label: "Scanner",
                  theme: theme,
                ),
                _buildNavItem(
                  index: 3,
                  icon: Icons.supervised_user_circle_rounded,
                  label: "Family",
                  theme: theme,
                ),
                _buildNavItem(
                  index: 4,
                  icon: Icons.settings_suggest_rounded,
                  label: "Settings",
                  theme: theme,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required ThemeData theme,
  }) {
    final isSelected = navigationShell.currentIndex == index;
    final activeColor = AppColors.primary;
    final inactiveColor = theme.brightness == Brightness.dark 
        ? const Color(0xFF64748B) 
        : AppColors.textSecondary;

    return InkWell(
      onTap: () => _onBranchSelected(index),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: Icon(
                icon,
                color: isSelected ? activeColor : inactiveColor,
                size: 26,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: isSelected ? activeColor : inactiveColor,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
