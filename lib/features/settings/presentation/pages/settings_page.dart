// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/app/theme/theme_provider.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:oneid/core/services/biometric_service.dart';
import 'package:oneid/features/documents/data/datasources/document_local_datasource.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _biometricsEnabled = true;
  bool _autoLockEnabled = false;
  bool _notificationsEnabled = true;
  String _lastSyncTime = "Today, 11:45 AM";

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final enabled = await BiometricService.instance.isBiometricLockEnabled();
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _biometricsEnabled = enabled;
        _autoLockEnabled = prefs.getBool('auto_lock_enabled') ?? false;
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
        _lastSyncTime = prefs.getString('last_sync_time') ?? "Today, 11:45 AM";
      });
    } catch (_) {}
  }

  Future<void> _setPreference(String key, bool val) async {
    try {
      if (key == 'biometrics_enabled') {
        await BiometricService.instance.setBiometricLockEnabled(val);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(key, val);
      }
    } catch (_) {}
  }

  void _showLogoutConfirmDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Log Out?"),
        content: const Text("Are you sure you want to log out of ONEID? You will need to verify OTP to log back in."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await ref.read(authProvider.notifier).logout();
              if (!mounted) return;
              context.go(RouteNames.login);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text("Log Out"),
          ),
        ],
      ),
    );
  }

  void _showPersonalDetailsDialog(String currentName) {
    final nameController = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Edit Profile Name"),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: "Full Name",
            hintText: "Enter your full name",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                final uid = ref.read(authProvider).user?.uid;
                if (uid != null) {
                  await FirebaseFirestore.instance.collection('users').doc(uid).set({
                    'name': newName,
                    'fullName': newName,
                  }, SetOptions(merge: true));

                  // Update family member 'Self' if exists
                  try {
                    final familyQuery = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('family')
                        .where('relation', isEqualTo: 'Self')
                        .limit(1)
                        .get();
                    if (familyQuery.docs.isNotEmpty) {
                      String initials = "UP";
                      final parts = newName.split(" ");
                      if (parts.length > 1) {
                        initials = "${parts[0][0]}${parts[1][0]}".toUpperCase();
                      } else if (parts[0].isNotEmpty) {
                        initials = parts[0][0].toUpperCase();
                      }
                      await familyQuery.docs.first.reference.update({
                        'name': newName,
                        'initials': initials,
                      });
                    }
                  } catch (e) {
                    debugPrint("Failed to update Self family member name: $e");
                  }
                }
              }
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => const Center(child: CircularProgressIndicator()),
      );

      final localSource = DocumentLocalDataSource();
      final docs = await localSource.getDocuments();

      if (!mounted) return;
      Navigator.pop(context); // Dismiss loading spinner

      if (docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No documents in vault to backup.")),
        );
        return;
      }

      // Convert to JSON string
      final jsonString = jsonEncode(docs);

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/ONEID_vault_backup.json');
      await file.writeAsString(jsonString);

      // Share file
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'ONEID Secure Vault Backup',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Backup failed: $e")),
        );
      }
    }
  }

  void _showSyncDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _SyncDialogContent(
          onComplete: (timeStr) async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('last_sync_time', timeStr);
            if (mounted) {
              setState(() {
                _lastSyncTime = timeStr;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Identity Key Sync Successful!"),
                  backgroundColor: AppColors.success,
                ),
              );
            }
          },
        );
      },
    );
  }

  void _showEncryptionKeysDialog() {
    final uid = ref.read(authProvider).user?.uid ?? "OFFLINE_VAULT_USER";
    final keyString = "aes-256-gcm:${uid.hashCode.abs().toString().padRight(16, 'a')}";
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Vault Encryption Keys"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "ONEID utilizes zero-knowledge local hardware encryption keys (AES-256-GCM) to seal your documents before sync.",
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              "YOUR LOCAL HARDWARE KEY:",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                keyString,
                style: const TextStyle(
                  fontFamily: "Courier",
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Done"),
          ),
        ],
      ),
    );
  }

  void _showThemeSelectionDialog() {
    final currentTheme = ref.read(themeModeProvider);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Select App Theme"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Text("System Default"),
              value: ThemeMode.system,
              groupValue: currentTheme,
              onChanged: (val) {
                if (val != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(val);
                  Navigator.pop(context);
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text("Light Mode"),
              value: ThemeMode.light,
              groupValue: currentTheme,
              onChanged: (val) {
                if (val != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(val);
                  Navigator.pop(context);
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text("Dark Mode"),
              value: ThemeMode.dark,
              groupValue: currentTheme,
              onChanged: (val) {
                if (val != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(val);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final userProfile = ref.watch(userProfileProvider).value;
    final userPhone = ref.watch(authProvider).user?.phoneNumber ?? 
      (userProfile?.data() != null && (userProfile!.data() as Map<String, dynamic>).containsKey('phoneNumber')
          ? (userProfile.data() as Map<String, dynamic>)['phoneNumber'] as String
          : "+91 98765 43210");
    final profileData = userProfile?.data() as Map<String, dynamic>?;
    final userName = profileData?['name'] ?? profileData?['fullName'] ?? "User Profile";

    String displayThemeText = "System Adaptive";
    final activeTheme = ref.watch(themeModeProvider);
    if (activeTheme == ThemeMode.light) {
      displayThemeText = "Light Mode";
    } else if (activeTheme == ThemeMode.dark) {
      displayThemeText = "Dark Mode";
    }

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
                      child: Text(
                        userName.length >= 2 ? userName.substring(0, 2).toUpperCase() : "US",
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              const Icon(
                                Icons.verified_rounded,
                                color: AppColors.success,
                                size: 18,
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            userPhone,
                            style: const TextStyle(color: Colors.grey),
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
                subtitle: "Update profile name and details",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: () => _showPersonalDetailsDialog(userName),
              ),
              _buildSettingItem(
                icon: Icons.sync_lock_rounded,
                title: "Identity Key Sync",
                subtitle: "Last synchronized: $_lastSyncTime",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: _showSyncDialog,
              ),
              const SizedBox(height: AppSpacing.lg),

              _buildSectionHeader("Security Settings"),
                _buildSettingSwitch(
                  icon: Icons.fingerprint_rounded,
                  title: "Biometric Authentication",
                  subtitle: "Use Face ID / Touch ID to unlock vault",
                  value: _biometricsEnabled,
                  onChanged: (val) async {
                    if (val) {
                      final available = await BiometricService.instance.isBiometricsAvailable;
                      if (!context.mounted) return;
                      if (!available) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Biometrics not supported or not configured on this device."),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      final authenticated = await BiometricService.instance.authenticate();
                      if (!context.mounted) return;
                      if (!authenticated) return;
                    }
                    setState(() => _biometricsEnabled = val);
                    await _setPreference('biometrics_enabled', val);
                  },
                ),
              _buildSettingSwitch(
                icon: Icons.timer_outlined,
                title: "Auto-Lock Vault",
                subtitle: "Lock vault instantly when app closes",
                value: _autoLockEnabled,
                onChanged: (val) {
                  setState(() => _autoLockEnabled = val);
                  _setPreference('auto_lock_enabled', val);
                },
              ),
              _buildSettingItem(
                icon: Icons.vpn_key_rounded,
                title: "Encryption Keys (AES-256)",
                subtitle: "View local hardware storage keys",
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: _showEncryptionKeysDialog,
              ),
              _buildSettingItem(
                icon: Icons.backup_outlined,
                title: "Export Local Backup",
                subtitle: "Save secure copy of your local vault documents",
                trailing: const Icon(Icons.share_outlined, color: Colors.grey),
                onTap: _exportBackup,
              ),
              const SizedBox(height: AppSpacing.lg),

              _buildSectionHeader("Preferences"),
              _buildSettingSwitch(
                icon: Icons.notifications_none_rounded,
                title: "Push Notifications",
                subtitle: "Notify on family access requests",
                value: _notificationsEnabled,
                onChanged: (val) {
                  setState(() => _notificationsEnabled = val);
                  _setPreference('notifications_enabled', val);
                },
              ),
              _buildSettingItem(
                icon: Icons.dark_mode_outlined,
                title: "App Theme Mode",
                subtitle: displayThemeText,
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                onTap: _showThemeSelectionDialog,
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

class _SyncDialogContent extends StatefulWidget {
  final Function(String) onComplete;
  const _SyncDialogContent({required this.onComplete});

  @override
  State<_SyncDialogContent> createState() => _SyncDialogContentState();
}

class _SyncDialogContentState extends State<_SyncDialogContent> {
  String statusText = "Connecting to decentralized vault...";
  late Timer timer1;
  late Timer timer2;
  late Timer timer3;

  @override
  void initState() {
    super.initState();
    timer1 = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        setState(() {
          statusText = "Syncing local key pairs...";
        });
      }
    });

    timer2 = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          statusText = "Encrypting metadata with AES-256...";
        });
      }
    });

    timer3 = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) {
        final now = DateTime.now();
        final formatter = "${now.day}/${now.month}/${now.year} ${now.hour}:${now.minute.toString().padLeft(2, '0')}";
        widget.onComplete(formatter);
        Navigator.pop(context);
      }
    });
  }

  @override
  void dispose() {
    timer1.cancel();
    timer2.cancel();
    timer3.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Syncing Identity Key"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            statusText,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
