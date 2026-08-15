import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/core/services/notification_service.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:oneid/core/utils/phone_utils.dart';
import 'package:oneid/core/widgets/skeleton_loader.dart';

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

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final currentUserName = userDoc.data()?['name'] ?? userDoc.data()?['fullName'] ?? 'User Profile';
      String selfInitials = "UP";
      if (currentUserName != 'User Profile') {
        final parts = currentUserName.split(" ");
        if (parts.length > 1) {
          selfInitials = "${parts[0][0]}${parts[1][0]}".toUpperCase();
        } else if (parts[0].isNotEmpty) {
          selfInitials = parts[0][0].toUpperCase();
        }
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('family')
          .get();

      // Automatically purge any legacy mock family data from database
      for (var doc in snapshot.docs) {
        final name = doc.data()['name']?.toString() ?? '';
        if (name == 'Priya Sharma' || name == 'Amit Sharma' || name == 'Rahul Sharma') {
          await doc.reference.delete();
        }
      }

      // Fetch fresh snapshot after cleanup
      final cleanSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('family')
          .get();

      if (cleanSnapshot.docs.isEmpty) {
        // Pre-populate with default family members (Only Self initially)
        final defaults = [
          {
            'name': currentUserName,
            'relation': 'Self',
            'role': 'Owner / Admin',
            'initials': selfInitials,
            'status': 'Fully Secured',
            'statusColorValue': AppColors.success.toARGB32(),
            'sharedDocs': 0,
            'permissions': {
              'aadhaar': true,
              'pan': true,
              'dl': true,
              'health': true,
            },
          },
        ];

        for (var member in defaults) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('family')
              .add(member);
        }
      } else {
        // If not empty, make sure the 'Self' member matches the current profile name
        final selfDocs = snapshot.docs.where((doc) => doc.data()['relation'] == 'Self');
        if (selfDocs.isNotEmpty) {
          final selfDoc = selfDocs.first;
          final selfData = selfDoc.data();
          if ((selfData['name'] == 'Rahul Sharma' || selfData['name'] == 'User Profile' || selfData['name'] != currentUserName) && currentUserName != 'User Profile') {
            await selfDoc.reference.update({
              'name': currentUserName,
              'initials': selfInitials,
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Failed to prepopulate family ring: $e");
    }
  }

  void _showPermissionsDialog(BuildContext context, Map<String, dynamic> member) {
    final permissions = Map<String, bool>.from(
      (member['permissions'] as Map<dynamic, dynamic>?)?.map(
        (k, v) => MapEntry(k.toString(), v as bool),
      ) ?? {
        'aadhaar': true,
        'pan': true,
        'dl': false,
        'health': true,
      },
    );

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
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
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
                          member['initials'] ?? 'FM',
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
                            member['name'] ?? '',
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
                  _buildSwitchTile("National ID (Aadhaar)", permissions['aadhaar'] ?? false, (newVal) {
                    setModalState(() {
                      permissions['aadhaar'] = newVal;
                    });
                  }),
                  _buildSwitchTile("Finance Docs (PAN)", permissions['pan'] ?? false, (newVal) {
                    setModalState(() {
                      permissions['pan'] = newVal;
                    });
                  }),
                  _buildSwitchTile("Travel Permits (DL)", permissions['dl'] ?? false, (newVal) {
                    setModalState(() {
                      permissions['dl'] = newVal;
                    });
                  }),
                  _buildSwitchTile("Health Insurance", permissions['health'] ?? false, (newVal) {
                    setModalState(() {
                      permissions['health'] = newVal;
                    });
                  }),
                  if (member['status'] == 'Invite Pending') ...[
                    const Divider(height: AppSpacing.xl),
                    Text(
                      "Invite Actions",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      "This family member has not yet paired their ONEID vault. Share this secure sync invitation to pair.",
                      style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 13),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final text = "Hey! Sync your secure vault documents with me using ONEID. Download the app and register with your phone number: ${member['phoneNumber'] ?? ''}";
                              SharePlus.instance.share(ShareParams(text: text));
                            },
                            icon: const Icon(Icons.share_rounded),
                            label: const Text("Share"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final text = "Hey! Sync your secure vault documents with me using ONEID. Download the app and register with your phone number: ${member['phoneNumber'] ?? ''}";
                              await Clipboard.setData(ClipboardData(text: text));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Invitation copied to clipboard!"),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.copy_rounded),
                            label: const Text("Copy Invite"),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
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
                                    .update({
                                  'permissions': permissions,
                                });
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(
                                      content: Text("Permissions updated for ${member['name']}"),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              }
                            } catch (e) {
                              debugPrint("Failed to update permissions: $e");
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
                          child: const Text("Save Changes"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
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

                  // Delete reciprocal family member doc in the target's collection
                  final linkedUid = member['linkedUid']?.toString();
                  if (linkedUid != null) {
                    final reciprocalQuery = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(linkedUid)
                        .collection('family')
                        .where('linkedUid', isEqualTo: uid)
                        .limit(1)
                        .get();
                    if (reciprocalQuery.docs.isNotEmpty) {
                      await reciprocalQuery.docs.first.reference.delete();
                    }
                  }

                  // Delete invitation if pending
                  final inviteId = member['inviteId']?.toString();
                  if (inviteId != null) {
                    await FirebaseFirestore.instance
                        .collection('invitations')
                        .doc(inviteId)
                        .delete();
                  }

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

  Widget _buildSwitchTile(String title, bool val, ValueChanged<bool> onChanged) {
    return SwitchListTile.adaptive(
      value: val,
      onChanged: onChanged,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      contentPadding: EdgeInsets.zero,
      activeThumbColor: AppColors.primary,
    );
  }

  void _showAddMemberSheet(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedRelation = 'Spouse';

    bool hasSearched = false;
    bool userFound = false;
    bool isSearching = false;
    String searchedName = '';
    String? linkedUid;
    String? officialPhoneNumber;
    String? searchError;
    String? targetFcmToken;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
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
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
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
                    Text(
                      hasSearched
                          ? (userFound
                              ? "User exists! Set relationship below to request link."
                              : "User not on ONEID. Create a pending invite profile.")
                          : "Enter phone number to search if they are on ONEID.",
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    if (searchError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          "Search failed: $searchError",
                          style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    if (!hasSearched) ...[
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: "Phone Number (with country code, e.g. +91...)",
                          prefixIcon: Icon(Icons.phone_iphone_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSearching
                              ? null
                              : () async {
                                  final phone = phoneController.text.trim();
                                  if (phone.isEmpty) return;

                                  final phoneRegex = RegExp(r'^(?:\+91|91|0)?[6-9]\d{9}$');
                                  if (!phoneRegex.hasMatch(phone)) {
                                    setModalState(() {
                                      searchError = "Please enter a valid 10-digit mobile number.";
                                    });
                                    return;
                                  }

                                  setModalState(() {
                                    isSearching = true;
                                    searchError = null;
                                  });

                                  try {
                                    final rawDigits = phone.replaceAll(RegExp(r'\D'), '');
                                    final List<String> searchQueries = [phone];
                                    if (rawDigits.length >= 10) {
                                      final last10 = rawDigits.substring(rawDigits.length - 10);
                                      searchQueries.addAll([
                                        last10,
                                        '+91$last10',
                                        '+91 $last10',
                                        '0$last10',
                                      ]);
                                    }

                                    final userQuery = await FirebaseFirestore.instance
                                        .collection('users')
                                        .where('phoneNumber', whereIn: searchQueries.toSet().toList())
                                        .limit(1)
                                        .get();

                                    if (userQuery.docs.isNotEmpty) {
                                      userFound = true;
                                      searchedName = userQuery.docs.first.data()['name'] ?? 'Registered User';
                                      linkedUid = userQuery.docs.first.id;
                                      officialPhoneNumber = userQuery.docs.first.data()['phoneNumber']?.toString();
                                      targetFcmToken = userQuery.docs.first.data()['fcmToken']?.toString();
                                      nameController.text = searchedName;
                                    } else {
                                      userFound = false;
                                      targetFcmToken = null;
                                    }
                                    hasSearched = true;
                                  } catch (e) {
                                    debugPrint("Firestore phone search failed: $e");
                                    setModalState(() {
                                      searchError = e.toString();
                                    });
                                    userFound = false;
                                    hasSearched = false;
                                  } finally {
                                    setModalState(() {
                                      isSearching = false;
                                    });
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
                          child: isSearching
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text("Search Phone Number"),
                        ),
                      ),
                    ] else ...[
                      if (userFound) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: AppColors.success),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  "Found: $searchedName",
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_rounded, color: AppColors.warning),
                              SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  "Phone number not registered on ONEID.",
                                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.warning),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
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
                      ],
                      DropdownButtonFormField<String>(
                        initialValue: selectedRelation,
                        decoration: const InputDecoration(
                          labelText: "Relationship",
                          prefixIcon: Icon(Icons.family_restroom_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                          ),
                        ),
                        items: ['Spouse', 'Child', 'Parent', 'Sibling', 'Grandparent', 'Uncle/Aunt', 'Other']
                            .map((relation) => DropdownMenuItem(
                                  value: relation,
                                  child: Text(relation),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setModalState(() {
                            selectedRelation = val ?? 'Spouse';
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setModalState(() {
                                  hasSearched = false;
                                  userFound = false;
                                  searchedName = '';
                                  linkedUid = null;
                                  officialPhoneNumber = null;
                                  nameController.clear();
                                  selectedRelation = 'Spouse';
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text("Back"),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (nameController.text.isEmpty && !userFound) return;
                                Navigator.pop(context);

                                try {
                                  final uid = ref.read(authProvider).user?.uid;
                                  if (uid != null) {
                                    final name = nameController.text.trim();
                                    final phone = normalizePhoneNumber((userFound && officialPhoneNumber != null)
                                        ? officialPhoneNumber!
                                        : phoneController.text.trim());
                                    String initials = "FM";
                                    if (name.isNotEmpty) {
                                      final parts = name.split(" ");
                                      if (parts.length > 1) {
                                        initials = "${parts[0][0]}${parts[1][0]}".toUpperCase();
                                      } else if (parts[0].isNotEmpty) {
                                        initials = parts[0][0].toUpperCase();
                                      }
                                    }

                                    // Get Current User's Name
                                    String fromName = 'Family Member';
                                    try {
                                      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
                                      fromName = userDoc.data()?['name'] ?? 'Family Member';
                                    } catch (e) {
                                      debugPrint("Failed to fetch current user profile name: $e");
                                    }

                                    // Create invitation record in root collection
                                    String? inviteId;
                                    try {
                                      final inviteDoc = await FirebaseFirestore.instance.collection('invitations').add({
                                        'fromUid': uid,
                                        'fromName': fromName,
                                        'toPhone': phone,
                                        'relation': selectedRelation,
                                        'status': 'pending',
                                        'timestamp': FieldValue.serverTimestamp(),
                                      });
                                      inviteId = inviteDoc.id;

                                      if (userFound && targetFcmToken != null) {
                                        await NotificationService.instance.sendPushNotification(
                                          token: targetFcmToken!,
                                          title: "Family Ring Invitation",
                                          body: "$fromName has invited you to join their Family Ring.",
                                        );
                                      }
                                    } catch (e) {
                                      debugPrint("Failed to create root invitation document: $e");
                                    }

                                    final String status = userFound ? 'Pending Approval' : 'Invite Pending';
                                    final int statusColor = AppColors.warning.toARGB32();

                                    await FirebaseFirestore.instance
                                        .collection('users')
                                        .doc(uid)
                                        .collection('family')
                                        .add({
                                      'name': userFound ? searchedName : name,
                                      'relation': selectedRelation,
                                      'phoneNumber': phone,
                                      'role': 'Member',
                                      'initials': initials,
                                      'status': status,
                                      'statusColorValue': statusColor,
                                      'sharedDocs': 0,
                                      'linkedUid': linkedUid,
                                      'inviteId': inviteId,
                                      'permissions': {
                                        'aadhaar': false,
                                        'pan': false,
                                        'dl': false,
                                        'health': false,
                                      },
                                    });

                                    // Trigger FCM push notification to target user
                                    if (userFound && linkedUid != null) {
                                      try {
                                        final targetDoc = await FirebaseFirestore.instance.collection('users').doc(linkedUid).get();
                                        final targetToken = targetDoc.data()?['fcmToken'];
                                        if (targetToken != null) {
                                          await NotificationService.instance.sendPushNotification(
                                            token: targetToken.toString(),
                                            title: "Family Ring Request",
                                            body: "$fromName wants to link with you as: $selectedRelation",
                                          );
                                        }
                                      } catch (e) {
                                        debugPrint("Failed to send client-side push notification: $e");
                                      }
                                    }

                                    if (mounted) {
                                      ScaffoldMessenger.of(this.context).showSnackBar(
                                        SnackBar(
                                          content: Text(userFound
                                              ? "Family member linked successfully!"
                                              : "Invite generated for non-registered user!"),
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
                              child: const Text("Confirm"),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          );
        },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Active background sync for sent invitations accepted by others
    ref.watch(acceptedInvitationsListenerProvider);

    // Listen for new incoming invitations and trigger local notification popups
    ref.listen(firestoreIncomingInvitationsProvider, (previous, next) {
      final previousList = previous?.value ?? [];
      final nextList = next.value ?? [];

      if (nextList.length > previousList.length) {
        final newInvite = nextList.firstWhere(
          (invite) => !previousList.any((prev) => prev['id'] == invite['id']),
          orElse: () => <String, dynamic>{},
        );
        if (newInvite.isNotEmpty) {
          _triggerIncomingInviteLocalNotification(newInvite);
        }
      }
    });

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
                  Expanded(
                    child: Column(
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 24),
                          onPressed: () async {
                            ref.invalidate(firestoreFamilyProvider);
                            ref.invalidate(firestoreIncomingInvitationsProvider);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Refreshing family members..."),
                                duration: Duration(milliseconds: 800),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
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

              // Incoming Requests
              ref.watch(firestoreIncomingInvitationsProvider).when(
                data: (invites) {
                  if (invites.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Incoming Vault Requests (${invites.length})",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ...invites.map((invite) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                      child: const Icon(Icons.family_restroom_rounded, color: AppColors.primary, size: 20),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            invite['fromName'] ?? 'Family Member',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            "Wants to link as: ${invite['relation'] ?? 'Member'}",
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () async {
                                        try {
                                          await FirebaseFirestore.instance
                                              .collection('invitations')
                                              .doc(invite['id'].toString())
                                              .update({'status': 'declined'});
                                        } catch (e) {
                                          debugPrint("Failed to decline invite: $e");
                                        }
                                      },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                        side: const BorderSide(color: AppColors.error),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: const Text("Decline"),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    ElevatedButton(
                                      onPressed: () async {
                                        try {
                                          final uid = ref.read(authProvider).user?.uid;
                                          if (uid == null) return;

                                          final fromUid = invite['fromUid']?.toString();
                                          if (fromUid == null) return;

                                          // 1. Update invitation status to accepted and include recipient's UID (toUid)
                                          await FirebaseFirestore.instance
                                              .collection('invitations')
                                              .doc(invite['id'].toString())
                                              .update({
                                            'status': 'accepted',
                                            'toUid': uid,
                                          });

                                          // 2. Fetch inviter's details
                                          final inviterDoc = await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(fromUid)
                                              .get();
                                          final inviterName = inviterDoc.data()?['name'] ?? 'Family Member';
                                          final inviterPhone = inviterDoc.data()?['phoneNumber'] ?? '';

                                          // 3. Fetch current user's details
                                          final myDoc = await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(uid)
                                              .get();
                                          final myName = myDoc.data()?['name'] ?? 'Family Member';
                                          final myPhone = myDoc.data()?['phoneNumber'] ?? '';

                                          // 4. Add reciprocal link inside both users' 'family' subcollections
                                          
                                          // Add inviter to my family list
                                          await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(uid)
                                              .collection('family')
                                              .add({
                                            'name': inviterName,
                                            'relation': 'Inviter',
                                            'phoneNumber': inviterPhone,
                                            'role': 'Co-Owner',
                                            'initials': inviterName.isNotEmpty ? inviterName[0].toUpperCase() : 'FI',
                                            'status': 'Fully Secured',
                                            'statusColorValue': AppColors.success.toARGB32(),
                                            'sharedDocs': 0,
                                            'linkedUid': fromUid,
                                            'permissions': {
                                              'aadhaar': true,
                                              'pan': true,
                                              'dl': true,
                                              'health': true,
                                            },
                                          });

                                          // Update my details inside inviter's family list
                                          final cleanMyPhone = myPhone.replaceAll(RegExp(r'\s+|-'), '');
                                          final myPhoneWith91 = cleanMyPhone.startsWith('+91') ? cleanMyPhone : '+91$cleanMyPhone';
                                          final myPhoneWithout91 = cleanMyPhone.startsWith('+91') ? cleanMyPhone.substring(3) : cleanMyPhone;
                                          final myPhoneWithShort91 = cleanMyPhone.startsWith('+91') ? cleanMyPhone.substring(1) : '91$cleanMyPhone';

                                          final inviterFamilyQuery = await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(fromUid)
                                              .collection('family')
                                              .where('phoneNumber', whereIn: [cleanMyPhone, myPhoneWith91, myPhoneWithout91, myPhoneWithShort91])
                                              .limit(1)
                                              .get();

                                          if (inviterFamilyQuery.docs.isNotEmpty) {
                                            await inviterFamilyQuery.docs.first.reference.update({
                                              'status': 'Fully Secured',
                                              'statusColorValue': AppColors.success.toARGB32(),
                                              'linkedUid': uid,
                                            });
                                          } else {
                                            // Fallback: create entry if not exists
                                            await FirebaseFirestore.instance
                                                .collection('users')
                                                .doc(fromUid)
                                                .collection('family')
                                                .add({
                                              'name': myName,
                                              'relation': invite['relation'] ?? 'Member',
                                              'phoneNumber': myPhone,
                                              'role': 'Member',
                                              'initials': myName.isNotEmpty ? myName[0].toUpperCase() : 'FM',
                                              'status': 'Fully Secured',
                                              'statusColorValue': AppColors.success.toARGB32(),
                                              'sharedDocs': 0,
                                              'linkedUid': uid,
                                              'permissions': {
                                                'aadhaar': true,
                                                'pan': true,
                                                'dl': true,
                                                'health': true,
                                              },
                                            });
                                          }
                                        } catch (e) {
                                          debugPrint("Failed to accept invite: $e");
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.success,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: const Text("Accept & Link"),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (err, stack) => const SizedBox.shrink(),
              ),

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
                      return RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(firestoreFamilyProvider);
                          ref.invalidate(firestoreIncomingInvitationsProvider);
                          await Future.delayed(const Duration(milliseconds: 800));
                        },
                        color: AppColors.primary,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                            Center(
                              child: Text(
                                "No family members linked yet.",
                                style: TextStyle(
                                  color: isDark ? Colors.white54 : AppColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final showBanner = members.length == 1 && members[0]['relation'] == 'Self';

                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(firestoreFamilyProvider);
                        ref.invalidate(firestoreIncomingInvitationsProvider);
                        await Future.delayed(const Duration(milliseconds: 800));
                      },
                      color: AppColors.primary,
                      child: ListView.builder(
                        itemCount: showBanner ? 2 : members.length,
                        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                        itemBuilder: (context, index) {
                        if (showBanner && index == 1) {
                          return Container(
                            margin: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.lg),
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.group_add_rounded,
                                    color: AppColors.primary,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  "Build Your Family Ring",
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  "Share documents securely with your family members and track permissions in real-time.",
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                ElevatedButton.icon(
                                  onPressed: () => _showAddMemberSheet(context),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text("Add Family Member"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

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
                          child: InkWell(
                            onTap: () => _showPermissionsDialog(context, member),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  CircleAvatar(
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
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          member['name'] ?? 'Member',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          "${member['relation'] ?? ''} • ${member['role'] ?? 'Member'}",
                                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        member['status'] ?? 'Secured',
                                        style: TextStyle(
                                          color: statusColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "${member['sharedDocs'] ?? 0} shared docs",
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 11,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                  if (member['status'] == 'Invite Pending') ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    IconButton(
                                      icon: const Icon(Icons.share_rounded, size: 18, color: AppColors.primary),
                                      onPressed: () {
                                        final relation = member['relation'] ?? 'Relative';
                                        final msg = "Hey! Join my ONEID Secure Family Ring to securely access shared documents: https://oneid-d6720.firebaseapp.com/join?relation=$relation";
                                        // ignore: deprecated_member_use
                                        Share.share(msg);
                                      },
                                      tooltip: "Share Invite Link",
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
                  loading: () => ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 3,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                        ),
                        child: Row(
                          children: [
                            const SkeletonLoader(width: 48, height: 48, borderRadius: 24),
                            const SizedBox(width: AppSpacing.md),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SkeletonLoader(width: 120, height: 16),
                                  SizedBox(height: 6),
                                  SkeletonLoader(width: 80, height: 12),
                                ],
                              ),
                            ),
                            const SkeletonLoader(width: 60, height: 24, borderRadius: 12),
                          ],
                        ),
                      ),
                    ),
                  ),
                   error: (e, s) => const Center(child: Text("Unable to retrieve family ring. Please try again.")),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _triggerIncomingInviteLocalNotification(Map<String, dynamic> invite) async {
    final name = invite['fromName'] ?? 'Family Member';
    final relation = invite['relation'] ?? 'Member';

    final localNotifications = FlutterLocalNotificationsPlugin();
    const channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'This channel is used for important notifications.',
      importance: Importance.max,
      playSound: true,
    );

    await localNotifications.show(
      id: invite['id'].hashCode,
      title: 'Family Ring Request',
      body: '$name wants to link with you as: $relation',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }
}
