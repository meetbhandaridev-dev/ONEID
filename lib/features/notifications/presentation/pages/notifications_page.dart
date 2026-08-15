import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oneid/app/theme/app_colors.dart';
import 'package:oneid/app/theme/app_spacing.dart';
import 'package:oneid/features/auth/presentation/providers/auth_provider.dart';
import 'package:oneid/core/services/notification_service.dart';
import 'package:oneid/core/widgets/skeleton_loader.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomingInvitesAsync = ref.watch(firestoreIncomingInvitationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Notifications",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: incomingInvitesAsync.when(
          data: (invites) {
            if (invites.isEmpty) {
              return _buildEmptyState(context, isDark);
            }
            return ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.screen),
              itemCount: invites.length,
              itemBuilder: (context, index) {
                final invite = invites[index];
                return _buildInviteCard(context, ref, invite, isDark);
              },
            );
          },
          loading: () => ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.screen),
            itemCount: 2,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SkeletonLoader(width: 48, height: 48, borderRadius: 24),
                        const SizedBox(width: AppSpacing.md),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonLoader(width: 140, height: 16),
                              SizedBox(height: 6),
                              SkeletonLoader(width: 100, height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: const [
                        SkeletonLoader(width: 80, height: 36, borderRadius: 12),
                        SizedBox(width: AppSpacing.md),
                        SkeletonLoader(width: 80, height: 36, borderRadius: 12),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          error: (error, stack) => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text(
                "Unable to retrieve notifications. Please check your network.",
                style: TextStyle(color: AppColors.error),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_off_outlined,
              size: 64,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            "All Caught Up!",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: Text(
              "You don't have any pending requests or alerts at the moment.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInviteCard(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> invite,
    bool isDark,
  ) {
    final name = invite['fromName'] ?? 'Family Member';
    final relation = invite['relation'] ?? 'Member';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      color: isDark ? AppColors.darkSurface : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.2),
          width: 1,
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
                  radius: 24,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.family_restroom_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Wants to link as: $relation",
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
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
                      final uid = ref.read(authProvider).user?.uid;
                      if (uid == null) return;

                      final fromUid = invite['fromUid']?.toString();
                      if (fromUid == null) return;

                      // 1. Update invitation status to declined
                      await FirebaseFirestore.instance
                          .collection('invitations')
                          .doc(invite['id'].toString())
                          .update({'status': 'declined'});

                      // 2. Fetch current user's phone to use as a fallback identifier
                      final myDoc = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .get();
                      final myPhone = myDoc.data()?['phoneNumber'] ?? '';

                      // 3. Locate the member document in inviter's family subcollection (prefer inviteId, fallback to phone)
                      final familySnapshot = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(fromUid)
                          .collection('family')
                          .get();

                      DocumentReference? memberRef;
                      for (var doc in familySnapshot.docs) {
                        final data = doc.data();
                        final docInviteId = data['inviteId']?.toString();
                        if (docInviteId != null && docInviteId == invite['id'].toString()) {
                          memberRef = doc.reference;
                          break;
                        }
                      }

                      if (memberRef == null) {
                        final cleanMyPhone = myPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
                        for (var doc in familySnapshot.docs) {
                          final data = doc.data();
                          final docPhone = data['phoneNumber']?.toString();
                          if (docPhone != null) {
                            final cleanDocPhone = docPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
                            if (cleanDocPhone.length >= 10 && cleanMyPhone.length >= 10) {
                              final last10Doc = cleanDocPhone.substring(cleanDocPhone.length - 10);
                              final last10My = cleanMyPhone.substring(cleanMyPhone.length - 10);
                              if (last10Doc == last10My) {
                                memberRef = doc.reference;
                                break;
                              }
                            }
                          }
                        }
                      }

                      if (memberRef != null) {
                        await memberRef.update({
                          'status': 'Declined',
                          'statusColorValue': AppColors.error.toARGB32(),
                        });
                      }

                      // Fetch inviter profile and send decline notification
                      final inviterDoc = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(fromUid)
                          .get();
                      final inviterFcmToken = inviterDoc.data()?['fcmToken']?.toString();
                      if (inviterFcmToken != null) {
                        final myName = myDoc.data()?['name'] ?? 'Family Member';
                        await NotificationService.instance.sendPushNotification(
                          token: inviterFcmToken,
                          title: "Invitation Declined",
                          body: "$myName has declined your Family Ring invitation.",
                        );
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Request declined"),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    } catch (e) {
                      debugPrint("Failed to decline invite: $e");
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  child: const Text("Decline"),
                ),
                const SizedBox(width: AppSpacing.md),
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
                      final inviterName =
                          inviterDoc.data()?['name'] ?? 'Family Member';
                      final inviterPhone =
                          inviterDoc.data()?['phoneNumber'] ?? '';

                      // 3. Fetch current user's details
                      final myDoc = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .get();
                      final myName =
                          myDoc.data()?['name'] ?? 'Family Member';
                      final myPhone = myDoc.data()?['phoneNumber'] ?? '';

                      // 4. Add reciprocal link inside both users' 'family' subcollections
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .collection('family')
                          .add({
                        'name': inviterName,
                        'relation': 'Inviter',
                        'phoneNumber': inviterPhone,
                        'role': 'Co-Owner',
                        'initials': inviterName.isNotEmpty
                            ? inviterName[0].toUpperCase()
                            : 'FI',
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

                      // 5. Locate the member document in inviter's family subcollection
                      final familySnapshot = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(fromUid)
                          .collection('family')
                          .get();

                      DocumentReference? memberRef;
                      for (var doc in familySnapshot.docs) {
                        final data = doc.data();
                        final docInviteId = data['inviteId']?.toString();
                        if (docInviteId != null && docInviteId == invite['id'].toString()) {
                          memberRef = doc.reference;
                          break;
                        }
                      }

                      if (memberRef == null) {
                        final cleanMyPhone = myPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
                        for (var doc in familySnapshot.docs) {
                          final data = doc.data();
                          final docPhone = data['phoneNumber']?.toString();
                          if (docPhone != null) {
                            final cleanDocPhone = docPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
                            if (cleanDocPhone.length >= 10 && cleanMyPhone.length >= 10) {
                              final last10Doc = cleanDocPhone.substring(cleanDocPhone.length - 10);
                              final last10My = cleanMyPhone.substring(cleanMyPhone.length - 10);
                              if (last10Doc == last10My) {
                                memberRef = doc.reference;
                                break;
                              }
                            }
                          }
                        }
                      }

                      if (memberRef != null) {
                        await memberRef.update({
                          'status': 'Fully Secured',
                          'statusColorValue': AppColors.success.toARGB32(),
                          'linkedUid': uid,
                        });
                      } else {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(fromUid)
                            .collection('family')
                            .add({
                          'name': myName,
                          'relation': invite['relation'] ?? 'Member',
                          'phoneNumber': myPhone,
                          'role': 'Member',
                          'initials': myName.isNotEmpty
                              ? myName[0].toUpperCase()
                              : 'FM',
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

                      // Send FCM push notification to inviter
                      final inviterFcmToken = inviterDoc.data()?['fcmToken']?.toString();
                      if (inviterFcmToken != null) {
                        await NotificationService.instance.sendPushNotification(
                          token: inviterFcmToken,
                          title: "Invitation Accepted",
                          body: "$myName has accepted your Family Ring invitation.",
                        );
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Vault linked successfully!"),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      debugPrint("Failed to accept invite: $e");
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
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
  }
}
