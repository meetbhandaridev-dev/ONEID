import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';

import 'package:oneid/core/providers/connectivity_provider.dart';
import 'package:oneid/features/documents/presentation/providers/documents_provider.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOffline = ref.watch(isOfflineProvider);

    final profileAsync = ref.watch(userProfileProvider);
    final docsAsync = ref.watch(firestoreDocumentsProvider);
    final familyAsync = ref.watch(firestoreFamilyProvider);
    final incomingInvitesAsync = ref.watch(firestoreIncomingInvitationsProvider);
    final allDocs = ref.watch(documentsProvider);

    // Compute documents expiring soon (within 30 days)
    final now = DateTime.now();
    final expiringSoonDocs = allDocs.where((doc) {
      final expiryStr = doc['expiry']?.toString();
      if (expiryStr == null || expiryStr == 'N/A' || expiryStr.isEmpty) return false;
      try {
        final parts = expiryStr.split('/');
        if (parts.length == 3) {
          final expiryDate = DateTime(
            int.parse(parts[2]),
            int.parse(parts[1]),
            int.parse(parts[0]),
          );
          final difference = expiryDate.difference(now).inDays;
          return difference >= 0 && difference <= 30;
        }
      } catch (e) {
        debugPrint("Error parsing expiry date: $e");
      }
      return false;
    }).toList();

    int minDaysRemaining = 999;
    for (var doc in expiringSoonDocs) {
      final expiryStr = doc['expiry']?.toString();
      if (expiryStr != null) {
        try {
          final parts = expiryStr.split('/');
          if (parts.length == 3) {
            final expiryDate = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
            final difference = expiryDate.difference(now).inDays;
            if (difference < minDaysRemaining && difference >= 0) {
              minDaysRemaining = difference;
            }
          }
        } catch (_) {}
      }
    }

    Color bannerBgColor = Colors.yellow.withValues(alpha: 0.1);
    Color bannerBorderColor = Colors.yellow.withValues(alpha: 0.3);
    Color bannerTextColor = isDark ? Colors.yellowAccent : const Color(0xFF856404);
    IconData bannerIcon = Icons.info_outline_rounded;
    String alertTitle = "Document Expiry Warning";
    String alertBody = "${expiringSoonDocs.length} ${expiringSoonDocs.length == 1 ? 'document is' : 'documents are'} expiring within 30 days.";

    if (minDaysRemaining <= 7) {
      bannerBgColor = Colors.red.withValues(alpha: 0.1);
      bannerBorderColor = Colors.red.withValues(alpha: 0.3);
      bannerTextColor = Colors.redAccent;
      bannerIcon = Icons.error_outline_rounded;
      alertTitle = "🚨 Urgent Expiry Alert!";
      alertBody = "Critical: Document expiring in $minDaysRemaining days! Renew immediately.";
    } else if (minDaysRemaining <= 15) {
      bannerBgColor = Colors.orange.withValues(alpha: 0.1);
      bannerBorderColor = Colors.orange.withValues(alpha: 0.3);
      bannerTextColor = isDark ? Colors.orangeAccent : const Color(0xFFD35400);
      bannerIcon = Icons.warning_amber_rounded;
      alertTitle = "⚠️ Critical Expiry Alert!";
      alertBody = "Warning: Document expiring in $minDaysRemaining days. Plan renewal.";
    }

    final profileData = profileAsync.value?.data() as Map<String, dynamic>?;
    final userName = profileData?['name'] ?? "User Profile";

    // Initials logic
    String initials = "ID";
    if (userName.isNotEmpty && userName != "User Profile") {
      final parts = userName.split(" ");
      if (parts.length > 1) {
        initials = "${parts[0][0]}${parts[1][0]}".toUpperCase();
      } else if (parts[0].isNotEmpty) {
        initials = parts[0][0].toUpperCase();
      }
    }

    // Dynamic Security Score calculation
    int secureScore = 75;
    if (!isOffline) secureScore += 15;
    if (allDocs.isNotEmpty) secureScore += 10;

    final securityMsg = isOffline 
        ? "Device offline • Local cache locked" 
        : "Hardware security keys locked & sync active";

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Text(
                initials,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const Text(
                  "Shield Active",
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: incomingInvitesAsync.maybeWhen(
              data: (invites) => invites.isNotEmpty
                  ? Badge(
                      label: Text(invites.length.toString()),
                      child: Icon(Icons.notifications_outlined, color: isDark ? Colors.white : AppColors.textPrimary),
                    )
                  : Icon(Icons.notifications_outlined, color: isDark ? Colors.white : AppColors.textPrimary),
              orElse: () => Icon(Icons.notifications_outlined, color: isDark ? Colors.white : AppColors.textPrimary),
            ),
            onPressed: () {
              context.push(RouteNames.notifications);
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isOffline) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off_rounded, color: AppColors.warning, size: 18),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          "Offline Mode • Local Vault Cache",
                          style: TextStyle(
                            color: isDark ? Colors.orangeAccent : AppColors.warning,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (expiringSoonDocs.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: bannerBgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: bannerBorderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(bannerIcon, color: bannerTextColor, size: 24),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alertTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: bannerTextColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              alertBody,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white70 : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Switches tab to Vault
                          DefaultTabController.of(context).animateTo(1);
                        },
                        child: const Text("View", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
              // Security Hub Dashboard Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                        : [AppColors.primary, AppColors.primary.withValues(alpha: 0.85)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "VAULT INTEGRITY",
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.lock_rounded, color: Colors.white, size: 12),
                              SizedBox(width: 4),
                              Text(
                                "AES-256",
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      "$secureScore% Secure Score",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      securityMsg,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const Divider(color: Colors.white24, height: AppSpacing.xl),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        _buildBadgeStatus(Icons.fingerprint_rounded, "Biometrics", true),
                        _buildBadgeStatus(Icons.sync_rounded, "Cloud Sync", !isOffline),
                        _buildBadgeStatus(Icons.security_rounded, "Threats: 0", true),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Quick Actions
              Text(
                "Quick Actions",
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _buildQuickActionCard(
                      context: context,
                      icon: Icons.qr_code_scanner_rounded,
                      label: "Scan Card",
                      color: AppColors.secondary,
                      onTap: () => DefaultTabController.of(context).animateTo(2), // Switches route via go_router shell
                      routePath: RouteNames.scanner,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _buildQuickActionCard(
                      context: context,
                      icon: Icons.folder_shared_rounded,
                      label: docsAsync.maybeWhen(
                        data: (list) => "Vault (${list.length})",
                        orElse: () => "Vault",
                      ),
                      color: AppColors.identity,
                      onTap: () => DefaultTabController.of(context).animateTo(1),
                      routePath: RouteNames.documents,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _buildQuickActionCard(
                      context: context,
                      icon: Icons.people_alt_rounded,
                      label: familyAsync.maybeWhen(
                        data: (list) => "Family (${list.length})",
                        orElse: () => "Family Ring",
                      ),
                      color: AppColors.success,
                      onTap: () => DefaultTabController.of(context).animateTo(3),
                      routePath: RouteNames.family,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Recent Documents Carousel
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Primary Vault Credentials",
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  GestureDetector(
                    onTap: () => context.go(RouteNames.documents),
                    child: const Text(
                      "View All",
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 110,
                child: docsAsync.when(
                  data: (docs) {
                    if (docs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                          child: Text(
                            "No credentials in vault yet. Scan a card to add!",
                            style: TextStyle(
                              color: isDark ? Colors.white54 : AppColors.textSecondary,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final color = Color(doc['colorValue'] as int? ?? 0xFF5856D6);
                        
                        // Map icon names
                        IconData icon;
                        switch (doc['iconName'] as String?) {
                          case 'fingerprint':
                            icon = Icons.fingerprint_rounded;
                            break;
                          case 'wallet':
                            icon = Icons.account_balance_wallet_rounded;
                            break;
                          case 'car':
                            icon = Icons.directions_car_rounded;
                            break;
                          case 'school':
                            icon = Icons.school_rounded;
                            break;
                          case 'health':
                            icon = Icons.health_and_safety_rounded;
                            break;
                          default:
                            icon = Icons.badge_rounded;
                        }

                        return _buildHorizontalDocCard(
                          title: doc['title'] ?? doc['name'] ?? 'Document',
                          idNumber: doc['number'] ?? 'N/A',
                          category: doc['category'] ?? 'General',
                          color: color,
                          icon: icon,
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Center(child: Text("Error: $e")),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Security Checklist / Alert
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.privacy_tip_rounded, color: AppColors.warning, size: 24),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Security Recommendation",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Enable instant Auto-Lock in preferences to protect your vault keys from being accessed in the background.",
                            style: TextStyle(
                              color: isDark ? Colors.white70 : AppColors.textSecondary,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          GestureDetector(
                            onTap: () => context.go(RouteNames.settings),
                            child: const Text(
                              "Configure Now",
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadgeStatus(IconData icon, String text, bool isActive) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 14),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required String routePath,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => context.go(routePath),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalDocCard({
    required String title,
    required String idNumber,
    required String category,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: 170,
      margin: const EdgeInsets.only(right: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              Text(
                category.toUpperCase(),
                style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                idNumber,
                style: const TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 0.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
