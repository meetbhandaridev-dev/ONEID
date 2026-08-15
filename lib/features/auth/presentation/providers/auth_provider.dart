import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oneid/features/documents/presentation/providers/documents_provider.dart';

class AuthState {
  final User? user;
  final String? verificationId;
  final bool isLoading;
  final String? errorMessage;
  final bool codeSent;
  final bool isAuthenticated;
  final String? generatedOtp;
  final bool isNewUser;

  AuthState({
    this.user,
    this.verificationId,
    this.isLoading = false,
    this.errorMessage,
    this.codeSent = false,
    this.isAuthenticated = false,
    this.generatedOtp,
    this.isNewUser = false,
  });

  AuthState copyWith({
    User? user,
    String? verificationId,
    bool? isLoading,
    String? errorMessage,
    bool? codeSent,
    bool? isAuthenticated,
    String? generatedOtp,
    bool? isNewUser,
  }) {
    return AuthState(
      user: user ?? this.user,
      verificationId: verificationId ?? this.verificationId,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      codeSent: codeSent ?? this.codeSent,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      generatedOtp: generatedOtp ?? this.generatedOtp,
      isNewUser: isNewUser ?? this.isNewUser,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  AuthState build() {
    User? currentUser;
    try {
      currentUser = _auth.currentUser;
    } catch (_) {
      currentUser = null;
    }
    return AuthState(
      user: currentUser,
      isAuthenticated: currentUser != null,
    );
  }

  Future<bool> directSimLogin(String phoneNumber) async {
    state = state.copyWith(isLoading: true, errorMessage: null, verificationId: phoneNumber);
    try {
      debugPrint("Direct SIM Verification: Attempting direct login via email/password...");
      final cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
      final email = "$cleanPhone@oneid.com";
      final password = "${cleanPhone}oneid_secure_salt_2026_pwd";

      UserCredential userCredential;
      try {
        userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        ).timeout(const Duration(seconds: 10));
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
          try {
            userCredential = await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            ).timeout(const Duration(seconds: 10));
          } on FirebaseAuthException catch (createErr) {
            if (createErr.code == 'email-already-in-use') {
              rethrow;
            } else {
              rethrow;
            }
          }
        } else if (e.code == 'network-request-failed') {
          throw FirebaseAuthException(
            code: 'network-request-failed',
            message: 'A network error occurred. Please check your internet connection and try again.',
          );
        } else {
          rethrow;
        }
      }

      final user = userCredential.user;

      if (user != null) {
        // Save phone number locally in SharedPreferences for instant retrieval
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_phone_number', phoneNumber);
        } catch (e) {
          debugPrint("Failed to save phone number to SharedPreferences: $e");
        }

        // Check if this user's profile is already completed in Firestore (with 10s timeout)
        bool isNew = true;
        try {
          final userDoc = await _firestore.collection('users').doc(user.uid).get()
              .timeout(const Duration(seconds: 10));
          if (userDoc.exists && userDoc.data()?['profileCompleted'] == true) {
            isNew = false;
          }
        } catch (e) {
          debugPrint("Failed to check profile completion status: $e");
        }

        // Record authenticated user in Cloud Firestore (with 10s timeout)
        try {
          await _firestore.collection('users').doc(user.uid).set({
            'phoneNumber': phoneNumber,
            'lastLogin': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));
        } catch (e) {
          debugPrint("Firestore write timed out, continuing with offline session: $e");
        }

        state = state.copyWith(
          user: user,
          isAuthenticated: true,
          isLoading: false,
          isNewUser: isNew,
        );
        return true;
      } else {
        state = state.copyWith(
          user: null,
          isAuthenticated: false,
          isLoading: false,
        );
        return false;
      }
    } catch (e) {
      debugPrint("Direct SIM verification error: $e");
      String friendlyError = e.toString();
      if (e is FirebaseAuthException) {
        friendlyError = e.message ?? "Firebase Authentication Error (${e.code})";
      } else if (e.toString().contains("Timeout") || e.toString().contains("timeout")) {
        friendlyError = "Connection timed out. Please check your network stability and try again.";
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: friendlyError,
      );
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      
      // Invalidate all providers to clear old user data/errors
      ref.invalidate(userProfileProvider);
      ref.invalidate(firestoreDocumentsProvider);
      ref.invalidate(firestoreFamilyProvider);
      ref.invalidate(firestoreIncomingInvitationsProvider);
      ref.invalidate(documentsProvider);

      // Clear local database to prevent leftover cached credentials from showing up
      final localDataSource = ref.read(documentLocalDataSourceProvider);
      await localDataSource.clearAll();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_phone_number');
    } catch (_) {}
    state = AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});

final userProfileProvider = StreamProvider<DocumentSnapshot?>((ref) {
  final uid = ref.watch(authProvider).user?.uid;
  if (uid == null) return Stream.value(null);
  return FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
});

final firestoreDocumentsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final uid = ref.watch(authProvider).user?.uid;
  if (uid == null) return Stream.value([]);
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('documents')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
});

final firestoreFamilyProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final uid = ref.watch(authProvider).user?.uid;
  if (uid == null) return Stream.value([]);
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('family')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
});

final firestoreIncomingInvitationsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final userDoc = ref.watch(userProfileProvider).value;
  if (userDoc == null || !userDoc.exists) return Stream.value([]);
  final data = userDoc.data() as Map<String, dynamic>?;
  final phone = data?['phoneNumber']?.toString();
  if (phone == null || phone.isEmpty) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('invitations')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((snapshot) {
        final list = snapshot.docs.map((d) => {...d.data(), 'id': d.id}).toList();
        return list.where((item) {
          final toPhone = item['toPhone']?.toString();
          if (toPhone == null) return false;

          final cleanTo = toPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
          final cleanUser = phone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');

          if (cleanTo.length < 10 || cleanUser.length < 10) {
            return cleanTo == cleanUser;
          }

          final last10To = cleanTo.substring(cleanTo.length - 10);
          final last10User = cleanUser.substring(cleanUser.length - 10);
          return last10To == last10User;
        }).toList();
      });
});

final acceptedInvitationsListenerProvider = StreamProvider<void>((ref) {
  final uid = ref.watch(authProvider).user?.uid;
  if (uid == null) return Stream.value(null);

  final firestore = FirebaseFirestore.instance;

  return firestore
      .collection('invitations')
      .where('fromUid', isEqualTo: uid)
      .where('status', isEqualTo: 'accepted')
      .snapshots()
      .asyncMap((snapshot) async {
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final inviteId = doc.id;
          final toUid = data['toUid']?.toString();
          final toPhone = data['toPhone']?.toString();

          if (toUid == null) continue;

          // Find the family member document in our family subcollection
          final familyQuery = await firestore
              .collection('users')
              .doc(uid)
              .collection('family')
              .get();

          DocumentReference? memberDocRef;
          for (var fDoc in familyQuery.docs) {
            final fData = fDoc.data();
            if (fData['inviteId']?.toString() == inviteId) {
              memberDocRef = fDoc.reference;
              break;
            }
          }

          // Fallback to phone number matching if inviteId wasn't found/set
          if (memberDocRef == null && toPhone != null) {
            final cleanToPhone = toPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
            for (var fDoc in familyQuery.docs) {
              final fData = fDoc.data();
              final fPhone = fData['phoneNumber']?.toString();
              if (fPhone != null) {
                final cleanFPhone = fPhone.replaceAll(RegExp(r'\s+|-|\(|\)'), '');
                if (cleanFPhone.length >= 10 && cleanToPhone.length >= 10) {
                  final last10F = cleanFPhone.substring(cleanFPhone.length - 10);
                  final last10To = cleanToPhone.substring(cleanToPhone.length - 10);
                  if (last10F == last10To) {
                    memberDocRef = fDoc.reference;
                    break;
                  }
                }
              }
            }
          }

          // If found, update the family member document to Fully Secured and link the UID
          if (memberDocRef != null) {
            final fSnapshot = await memberDocRef.get();
            final fData = fSnapshot.data() as Map<String, dynamic>?;
            if (fData != null && fData['status'] != 'Fully Secured') {
              await memberDocRef.update({
                'status': 'Fully Secured',
                'statusColorValue': 0xFF34C759,
                'linkedUid': toUid,
              });
              debugPrint("Real-time sync: Family member with inviteId $inviteId/phone $toPhone updated to Fully Secured.");
            }
          }
        }
      });
});
