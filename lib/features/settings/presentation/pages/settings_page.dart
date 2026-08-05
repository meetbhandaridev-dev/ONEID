import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _biometricsEnabled = true;
  bool _autoLockEnabled = false;
  bool _notificationsEnabled = true;

  void _showLogoutConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Log Out?"),
        content: const Text("Are you sure you want to log out of ONEID? You will need to verify OTP to log back in."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go(RouteNames.login);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text("Log Out"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Settings",
                style: theme.textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 32,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "Manage your vault and security credentials.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // User Profile Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                      child: const Text(
                        "RS",
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                "Rahul Sharma",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: AppSpacing.xs),
                              Icon(
                                Icons.verified_rounded,
                                color: AppColors.success,
                                size: 18,
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          Text(
                            "+91 98765 43210",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Settings Sections
              _buildSectionHeader("Account & Sync"),
              _buildSettingItem(
                icon: Icons.person_outline_rounded,
                title: "Personal Information",
                subtitle: "Name, Date of birth, Address info",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () {},
              ),
              _buildSettingItem(
                icon: Icons.sync_lock_rounded,
                title: "Identity Key Sync",
                subtitle: "Last synchronized: Today, 11:45 AM",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () {},
              ),
              const SizedBox(height: AppSpacing.lg),

              _buildSectionHeader("Security Settings"),
              _buildSettingSwitch(
                icon: Icons.fingerprint_rounded,
                title: "Biometric Authentication",
                subtitle: "Use Face ID / Touch ID to unlock vault",
                value: _biometricsEnabled,
                onChanged: (val) => setState(() => _biometricsEnabled = val),
              ),
              _buildSettingSwitch(
                icon: Icons.timer_outlined,
                title: "Auto-Lock Vault",
                subtitle: "Lock vault instantly when app closes",
                value: _autoLockEnabled,
                onChanged: (val) => setState(() => _autoLockEnabled = val),
              ),
              _buildSettingItem(
                icon: Icons.vpn_key_rounded,
                title: "Encryption Keys (AES-256)",
                subtitle: "View local hardware storage keys",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () {},
              ),
              const SizedBox(height: AppSpacing.lg),

              _buildSectionHeader("Preferences"),
              _buildSettingSwitch(
                icon: Icons.notifications_none_rounded,
                title: "Push Notifications",
                subtitle: "Notify on family access requests",
                value: _notificationsEnabled,
                onChanged: (val) => setState(() => _notificationsEnabled = val),
              ),
              _buildSettingItem(
                icon: Icons.dark_mode_outlined,
                title: "App Theme Mode",
                subtitle: "System Adaptive",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () {},
              ),
              const SizedBox(height: AppSpacing.lg),

              _buildSectionHeader("App Info & Support"),
              _buildSettingItem(
                icon: Icons.info_outline_rounded,
                title: "Version & Licenses",
                subtitle: "ONEID v1.0.0 (Production Build)",
                trailing: const Text(
                  "Up to Date",
                  style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                onTap: () {},
              ),
              _buildSettingItem(
                icon: Icons.logout_rounded,
                title: "Log Out",
                subtitle: "Sign out of your device securely",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: _showLogoutConfirmDialog,
                iconColor: AppColors.error,
                titleColor: AppColors.error,
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: iconColor ?? AppColors.primary),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, color: titleColor),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  Widget _buildSettingSwitch({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: SwitchListTile.adaptive(
        secondary: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.primary,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
    );
  }
}
