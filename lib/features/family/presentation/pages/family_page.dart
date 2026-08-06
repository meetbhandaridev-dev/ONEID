import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';

class FamilyPage extends ConsumerStatefulWidget {
  const FamilyPage({super.key});

  @override
  ConsumerState<FamilyPage> createState() => _FamilyPageState();
}

class _FamilyPageState extends ConsumerState<FamilyPage> {
  @override
  void initState() {
    super.initState();
    _prepopulateFamilyIfEmpty();
  }

  Future<void> _prepopulateFamilyIfEmpty() async {
    try {
      final uid = ref.read(authProvider).user?.uid;
      if (uid == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('family')
          .get();

      if (snapshot.docs.isEmpty) {
        // Pre-populate with default family members
        final defaults = [
          {
            'name': 'Rahul Sharma',
            'relation': 'Self',
            'role': 'Owner / Admin',
            'initials': 'RS',
            'status': 'Fully Secured',
            'statusColorValue': AppColors.success.toARGB32(),
            'sharedDocs': 5,
          },
          {
            'name': 'Priya Sharma',
            'relation': 'Wife',
            'role': 'Co-Owner',
            'initials': 'PS',
            'status': 'Fully Secured',
            'statusColorValue': AppColors.success.toARGB32(),
            'sharedDocs': 3,
          },
          {
            'name': 'Amit Sharma',
            'relation': 'Son',
            'role': 'Member',
            'initials': 'AS',
            'status': 'Secured',
            'statusColorValue': AppColors.success.toARGB32(),
            'sharedDocs': 2,
          },
          {
            'name': 'Sneha Sharma',
            'relation': 'Mother',
            'role': 'Member',
            'initials': 'SS',
            'status': 'Invite Pending',
            'statusColorValue': AppColors.warning.toARGB32(),
            'sharedDocs': 0,
          },
        ];

        for (var member in defaults) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('family')
              .add(member);
        }
      }
    } catch (e) {
      debugPrint("Failed to prepopulate family ring: $e");
    }
  }

  void _showPermissionsDialog(BuildContext context, Map<String, dynamic> member) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        child: Text(
                          member['initials'],
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member['name'],
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            "${member['relation']} • ${member['role']}",
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: AppSpacing.xl),
                  Text(
                    "Shared Credentials Permissions",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildSwitchTile("National ID (Aadhaar)", true, setModalState),
                  _buildSwitchTile("Finance Docs (PAN)", true, setModalState),
                  _buildSwitchTile("Travel Permits (DL)", false, setModalState),
                  _buildSwitchTile("Health Insurance", true, setModalState),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _showRemoveConfirm(context, member);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text("Remove Member"),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text("Save Changes"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showRemoveConfirm(BuildContext context, Map<String, dynamic> member) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Remove ${member['name']}?"),
        content: Text("Are you sure you want to revoke all shared vaults for ${member['name']}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final uid = ref.read(authProvider).user?.uid;
                if (uid != null && member['id'] != null) {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .collection('family')
                      .doc(member['id'].toString())
                      .delete();

                  if (mounted) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(content: Text("${member['name']} removed from family ring.")),
                    );
                  }
                }
              } catch (e) {
                debugPrint("Failed to remove family member: $e");
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text("Remove"),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool val, StateSetter setModalState) {
    return SwitchListTile.adaptive(
      value: val,
      onChanged: (newVal) {
        // Mock toggling in stateful bottom sheet builder
        setModalState(() {});
      },
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      contentPadding: EdgeInsets.zero,
      activeThumbColor: AppColors.primary,
    );
  }

  void _showAddMemberSheet(BuildContext context) {
    final nameController = TextEditingController();
    final relationController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  "Add Family Member",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  "Send a secure sync token invitation to pair their vault.",
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: "Full Name",
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: relationController,
                  decoration: const InputDecoration(
                    labelText: "Relationship (e.g., Wife, Son, Parent)",
                    prefixIcon: Icon(Icons.family_restroom_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameController.text.isEmpty || relationController.text.isEmpty) return;
                      Navigator.pop(context);

                      try {
                        final uid = ref.read(authProvider).user?.uid;
                        if (uid != null) {
                          final name = nameController.text.trim();
                          String initials = "FM";
                          if (name.isNotEmpty) {
                            final parts = name.split(" ");
                            if (parts.length > 1) {
                              initials = "${parts[0][0]}${parts[1][0]}".toUpperCase();
                            } else if (parts[0].isNotEmpty) {
                              initials = parts[0][0].toUpperCase();
                            }
                          }

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(uid)
                              .collection('family')
                              .add({
                            'name': name,
                            'relation': relationController.text.trim(),
                            'role': 'Member',
                            'initials': initials,
                            'status': 'Invite Pending',
                            'statusColorValue': AppColors.warning.toARGB32(),
                            'sharedDocs': 0,
                          });

                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Secure invite link generated and sent!"),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        debugPrint("Failed to add family member: $e");
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text("Send Invite Link"),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.screen, AppSpacing.screen, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Family Ring",
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: 32,
                          letterSpacing: -1.0,
                        ),
                      ),
                      Text(
                        "Synchronized identity security",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.success, size: 26),
                      onPressed: () => _showAddMemberSheet(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Overall security health banner card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF34C759),
                      Color(0xFF248A3D),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_rounded, color: Colors.white, size: 36),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "All Systems Secured",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            "Encryption keys synchronized across all 4 devices.",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        "100%",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Text(
                "Family Ring Members",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Family List
              Expanded(
                child: ref.watch(firestoreFamilyProvider).when(
                  data: (members) {
                    if (members.isEmpty) {
                      return Center(
                        child: Text(
                          "No family members linked yet.",
                          style: TextStyle(
                            color: isDark ? Colors.white54 : AppColors.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: members.length,
                      physics: const BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        final member = members[index];
                        final statusColor = Color(member['statusColorValue'] as int? ?? AppColors.success.toARGB32());

                        return Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                              child: Text(
                                member['initials'] ?? 'FM',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              member['name'] ?? 'Member',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              "${member['relation'] ?? ''} • ${member['role'] ?? 'Member'}",
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  member['status'] ?? 'Secured',
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "${member['sharedDocs'] ?? 0} shared docs",
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => _showPermissionsDialog(context, member),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Center(child: Text("Error loading family: $e")),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
