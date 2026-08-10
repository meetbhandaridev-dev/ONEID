import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:oneid/app/theme/app_colors.dart';

import 'package:oneid/app/router/route_names.dart';

class NavigationShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const NavigationShell({
    required this.navigationShell,
    super.key,
  });

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> with WidgetsBindingObserver {
  DateTime? _lastPressedAt;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedAt != null) {
        final elapsed = DateTime.now().difference(_pausedAt!).inSeconds;
        if (elapsed > 30) {
          context.go(RouteNames.pinLock);
        }
      }
      _pausedAt = null;
    }
  }

  void _onBranchSelected(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // If not on Home tab, navigate back to Home tab (index 0)
        if (widget.navigationShell.currentIndex != 0) {
          _onBranchSelected(0);
          return;
        }

        // If already on Home tab, require double back press to show exit dialog
        final now = DateTime.now();
        if (_lastPressedAt == null || now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
          _lastPressedAt = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Press back again to exit ONEID",
                style: TextStyle(color: isDark ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
              ),
              duration: const Duration(seconds: 2),
              backgroundColor: isDark ? Colors.white : AppColors.darkSurface,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          return;
        }

        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
              title: const Text("Exit ONEID?", style: TextStyle(fontWeight: FontWeight.bold)),
              content: const Text("Are you sure you want to exit the application?"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("Cancel"),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text("Exit"),
                ),
              ],
            );
          },
        );

        if (shouldExit == true) {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> animation) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.08, 0.0),
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(widget.navigationShell.currentIndex),
            child: widget.navigationShell,
          ),
        ),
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
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required ThemeData theme,
  }) {
    final isSelected = widget.navigationShell.currentIndex == index;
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
