import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BiometricService {
  BiometricService._internal();
  static final BiometricService instance = BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();
  final _secureStorage = const FlutterSecureStorage();
  static const String _biometricEnabledKey = 'biometric_lock_enabled';

  /// Check if the device has biometric hardware capabilities and is enrolled
  Future<bool> get isBiometricsAvailable async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } catch (e) {
      debugPrint("Biometric Availability Error: $e");
      return false;
    }
  }

  /// Get enabled biometric lock status from secure storage
  Future<bool> isBiometricLockEnabled() async {
    final val = await _secureStorage.read(key: _biometricEnabledKey);
    return val == 'true';
  }

  /// Enable or disable biometric lock preference
  Future<void> setBiometricLockEnabled(bool enabled) async {
    await _secureStorage.write(key: _biometricEnabledKey, value: enabled ? 'true' : 'false');
  }

  /// Authenticates the user using biometric authentication.
  /// Returns true if successful.
  Future<bool> authenticate() async {
    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'Scan fingerprint or Face ID to unlock your ONEID vaults.',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      return didAuthenticate;
    } catch (e) {
      debugPrint("Biometric Authentication Error: $e");
      return false;
    }
  }
}
