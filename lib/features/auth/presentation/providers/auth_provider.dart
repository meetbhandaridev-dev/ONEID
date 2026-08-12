import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      debugPrint("Direct SIM Verification: Attempting direct login...");
      final userCredential = await _auth.signInAnonymously();
      final user = userCredential.user;

      if (user != null) {
        // Save phone number locally in SharedPreferences for instant retrieval
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_phone_number', phoneNumber);
        } catch (e) {
          debugPrint("Failed to save phone number to SharedPreferences: $e");
        }

        // Check if this phone number is already registered to another user profile (with 1.5s timeout)
        final phone = phoneNumber;
        bool isAlreadyRegistered = false;
        String? duplicateDocIdToDelete;
        try {
          final userQuery = await _firestore.collection('users')
              .where('phoneNumber', isEqualTo: phone)
              .limit(1)
              .get()
              .timeout(const Duration(milliseconds: 1500));
          if (userQuery.docs.isNotEmpty) {
            final existingUid = userQuery.docs.first.id;
            if (existingUid != user.uid) {
              isAlreadyRegistered = true;
              duplicateDocIdToDelete = existingUid;
            }
          }
        } catch (e) {
          debugPrint("Firestore registration verification timed out or bypassed: $e");
        }

        if (isAlreadyRegistered) {
          try {
            if (duplicateDocIdToDelete != null) {
              await _firestore.collection('users').doc(duplicateDocIdToDelete).delete();
            }
            isAlreadyRegistered = false;
          } catch (e) {
            debugPrint("Failed to clean up old duplicate profile doc: $e");
          }
        }

        if (isAlreadyRegistered) {
          await _auth.signOut();
          state = state.copyWith(
            isLoading: false,
            errorMessage: "This phone number is already registered on another account.",
          );
          return false;
        }

        // Check if this user's profile is already completed in Firestore
        bool isNew = true;
        try {
          final userDoc = await _firestore.collection('users').doc(user.uid).get()
              .timeout(const Duration(milliseconds: 1500));
          if (userDoc.exists && userDoc.data()?['profileCompleted'] == true) {
            isNew = false;
          }
        } catch (e) {
          debugPrint("Failed to check profile completion status: $e");
        }

        // Record authenticated user in Cloud Firestore (with 1.5s timeout)
        try {
          await _firestore.collection('users').doc(user.uid).set({
            'phoneNumber': phone,
            'lastLogin': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true)).timeout(const Duration(milliseconds: 1500));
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
      state = state.copyWith(
        isLoading: false,
        errorMessage: "Direct SIM Error: ${e.toString()}",
      );
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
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
