import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthState {
  final User? user;
  final String? verificationId;
  final bool isLoading;
  final String? errorMessage;
  final bool codeSent;
  final bool isAuthenticated;
  final String? generatedOtp;

  AuthState({
    this.user,
    this.verificationId,
    this.isLoading = false,
    this.errorMessage,
    this.codeSent = false,
    this.isAuthenticated = false,
    this.generatedOtp,
  });

  AuthState copyWith({
    User? user,
    String? verificationId,
    bool? isLoading,
    String? errorMessage,
    bool? codeSent,
    bool? isAuthenticated,
    String? generatedOtp,
  }) {
    return AuthState(
      user: user ?? this.user,
      verificationId: verificationId ?? this.verificationId,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      codeSent: codeSent ?? this.codeSent,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      generatedOtp: generatedOtp ?? this.generatedOtp,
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

  Future<String?> sendOtp(String phoneNumber, {
    required Function(String code) onCodeAutoRetrieval,
    required Function(String error) onError,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null, codeSent: false);

    try {
      // 1. Generate a random 6-digit OTP locally
      final random = Random();
      final otpCode = (100000 + random.nextInt(900000)).toString();

      // 2. Save the locally generated OTP in state and mark code sent
      state = state.copyWith(
        verificationId: phoneNumber,
        generatedOtp: otpCode,
        isLoading: false,
        codeSent: true,
      );
      return otpCode;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      onError(e.toString());
      return null;
    }
  }

  Future<bool> verifyOtp(String smsCode) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    if (state.verificationId == null) {
      state = state.copyWith(errorMessage: "No verification phone number found.");
      return false;
    }

    try {
      // Allow verification if entered code matches our locally generated code OR matches dummy sandbox code
      final isLocalMatch = smsCode == state.generatedOtp;
      final isSandboxMatch = (state.verificationId == "+919999999999" && smsCode == "123456");

      if (isLocalMatch || isSandboxMatch) {
        // Sign in anonymously in Firebase Auth (Real-time attempt)
        debugPrint("Firebase: Attempting real anonymous sign in...");
        final userCredential = await _auth.signInAnonymously();
        final user = userCredential.user;

        if (user != null) {
          // Record authenticated user in Cloud Firestore (Real-time attempt)
          debugPrint("Firestore: Attempting real user record write...");
          await _firestore.collection('users').doc(user.uid).set({
            'phoneNumber': state.verificationId!,
            'createdAt': FieldValue.serverTimestamp(),
            'lastLogin': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

          state = state.copyWith(
            user: user,
            isAuthenticated: true,
            isLoading: false,
          );
          return true;
        } else {
          state = state.copyWith(
            isLoading: false,
            errorMessage: "Firebase: Returned an empty session user.",
          );
          return false;
        }
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: "Invalid OTP code entered.",
        );
        return false;
      }
    } catch (e) {
      debugPrint("Firebase/Firestore real-time verification error: $e");
      state = state.copyWith(
        isLoading: false,
        errorMessage: "Firebase/Firestore Error: ${e.toString()}",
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
