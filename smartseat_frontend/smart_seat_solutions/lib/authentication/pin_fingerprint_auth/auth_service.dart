import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class AuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Check if device supports biometrics
  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (e) {
      return false;
    }
  }

  // Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      return [];
    }
  }

  // Authenticate using Biometrics (mobile-like)
  Future<bool> authenticateWithBiometrics({
    String? reason,
    bool usePINFallback = true,
  }) async {
    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason ?? 'Please authenticate to access SmartSeat',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allow PIN fallback like mobile
        ),
      );
      return didAuthenticate;
    } catch (e) {
      print("Biometric Error: $e");
      return false;
    }
  }

  // Save PIN (SHA-256 hashed)
  Future<void> setPin(String pin) async {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    await _secureStorage.write(key: 'user_pin_hash', value: digest.toString());
    await _secureStorage.write(key: 'auth_enabled', value: 'true');
    await _secureStorage.write(key: 'pin_attempts', value: '0');
  }

  // Verify PIN
  Future<bool> verifyPin(String pin) async {
    final storedHash = await _secureStorage.read(key: 'user_pin_hash');
    if (storedHash == null) return false;

    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString() == storedHash;
  }

  // Check if authentication is enabled
  Future<bool> isAuthEnabled() async {
    final enabled = await _secureStorage.read(key: 'auth_enabled');
    return enabled == 'true';
  }

  // Get PIN attempt count and reset
  Future<int> getPinAttempts() async {
    final attemptsStr = await _secureStorage.read(key: 'pin_attempts') ?? '0';
    return int.tryParse(attemptsStr) ?? 0;
  }

  Future<void> incrementPinAttempts() async {
    final attempts = await getPinAttempts();
    await _secureStorage.write(key: 'pin_attempts', value: (attempts + 1).toString());
  }

  Future<void> resetPinAttempts() async {
    await _secureStorage.write(key: 'pin_attempts', value: '0');
  }

  // Disable authentication completely
  Future<void> disableAuthentication() async {
    await _secureStorage.deleteAll();
  }

  // Save/Load username
  Future<void> saveUsername(String username) async {
    await _secureStorage.write(key: 'username', value: username);
  }

  Future<String?> getStoredUsername() async {
    return await _secureStorage.read(key: 'username');
  }

  // Manage fingerprints (store names locally)
  Future<void> saveFingerprintName(String name) async {
    final fingerprints = await getFingerprints();
    fingerprints.add(name);
    await _secureStorage.write(key: 'fingerprints', value: jsonEncode(fingerprints));
  }

  Future<List<String>> getFingerprints() async {
    final data = await _secureStorage.read(key: 'fingerprints');
    if (data == null) return [];
    return List<String>.from(jsonDecode(data));
  }

  Future<void> deleteFingerprint(String name) async {
    final fingerprints = await getFingerprints();
    fingerprints.remove(name);
    await _secureStorage.write(key: 'fingerprints', value: jsonEncode(fingerprints));
  }

  Future<void> clearAllFingerprints() async {
    await _secureStorage.delete(key: 'fingerprints');
  }
}
