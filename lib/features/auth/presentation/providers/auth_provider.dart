import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthState {
  final User? user;
  final String? verificationId;
  final bool isLoading;
  final String? errorMessage;
  final bool codeSent;
  final bool isAuthenticated;

  AuthState({
    this.user,
    this.verificationId,
    this.isLoading = false,
    this.errorMessage,
    this.codeSent = false,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    User? user,
    String? verificationId,
    bool? isLoading,
    String? errorMessage,
    bool? codeSent,
    bool? isAuthenticated,
  }) {
    return AuthState(
      user: user ?? this.user,
      verificationId: verificationId ?? this.verificationId,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      codeSent: codeSent ?? this.codeSent,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Set the dummy credentials for seamless testing/development bypass
  static const String dummyPhoneNumber = "+919999999999";
  static const String dummyOtpCode = "123456";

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

  Future<void> sendOtp(String phoneNumber, {
    required Function(String code) onCodeAutoRetrieval,
    required Function(String error) onError,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null, codeSent: false);

    // Bypass Firebase completely if dummy test number is entered
    if (phoneNumber == dummyPhoneNumber) {
      await Future.delayed(const Duration(milliseconds: 800));
      state = state.copyWith(
        verificationId: "dummy_verification_id",
        isLoading: false,
        codeSent: true,
      );
      return;
    }

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          final userCredential = await _auth.signInWithCredential(credential);
          state = state.copyWith(
            user: userCredential.user,
            isAuthenticated: true,
            isLoading: false,
          );
        },
        verificationFailed: (FirebaseAuthException e) {
          state = state.copyWith(
            isLoading: false,
            errorMessage: e.message ?? "Verification failed.",
          );
          onError(e.message ?? "Verification failed.");
        },
        codeSent: (String verificationId, int? resendToken) {
          state = state.copyWith(
            verificationId: verificationId,
            isLoading: false,
            codeSent: true,
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          state = state.copyWith(verificationId: verificationId);
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      onError(e.toString());
    }
  }

  Future<bool> verifyOtp(String smsCode) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    // Check dummy verification bypass
    if (state.verificationId == "dummy_verification_id") {
      await Future.delayed(const Duration(milliseconds: 800));
      if (smsCode == dummyOtpCode) {
        state = state.copyWith(
          isAuthenticated: true,
          isLoading: false,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: "Invalid OTP code entered.",
        );
        return false;
      }
    }

    if (state.verificationId == null) {
      state = state.copyWith(errorMessage: "No verification code sent.");
      return false;
    }

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: state.verificationId!,
        smsCode: smsCode,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      state = state.copyWith(
        user: userCredential.user,
        isAuthenticated: true,
        isLoading: false,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message ?? "Invalid OTP code.",
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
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
