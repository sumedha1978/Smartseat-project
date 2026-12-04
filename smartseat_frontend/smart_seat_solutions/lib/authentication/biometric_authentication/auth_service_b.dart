//
//
//
// import 'dart:convert';
// import 'dart:math';
// import 'package:local_auth/local_auth.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:cryptography/cryptography.dart';
// import 'package:biometric_storage/biometric_storage.dart';
//
// class AuthService {
//   final LocalAuthentication _localAuth = LocalAuthentication();
//   final FlutterSecureStorage _store = const FlutterSecureStorage();
//
//   // ====== Device biometrics ======
//   Future<bool> canCheckBiometrics() async {
//     try {
//       final canCheck = await _localAuth.canCheckBiometrics;
//       final supported = await _localAuth.isDeviceSupported();
//       return canCheck || supported;
//     } catch (_) {
//       return false;
//     }
//   }
//
//   Future<List<BiometricType>> getAvailableBiometrics() async {
//     try {
//       return await _localAuth.getAvailableBiometrics();
//     } catch (_) {
//       return [];
//     }
//   }
//
//   Future<bool> authenticateDevice({String? reason, bool biometricOnly = true}) async {
//     try {
//       return await _localAuth.authenticate(
//         localizedReason: reason ?? 'Authenticate',
//         options: AuthenticationOptions(
//           stickyAuth: true,
//           biometricOnly: biometricOnly,
//           useErrorDialogs: true,
//         ),
//       );
//     } catch (_) {
//       return false;
//     }
//   }
//
//   // ====== User registry ======
//   Future<List<String>> getUserIds() async {
//     final raw = await _store.read(key: 'app:users');
//     if (raw == null || raw.isEmpty) return [];
//     return List<String>.from(jsonDecode(raw));
//   }
//
//   Future<void> _saveUserIds(List<String> ids) async {
//     await _store.write(key: 'app:users', value: jsonEncode(ids));
//   }
//
//   Future<void> registerUserProfile({
//     required String userId,
//     required String username,
//     String? displayName,
//   }) async {
//     final ids = await getUserIds();
//     if (!ids.contains(userId)) {
//       ids.add(userId);
//       await _saveUserIds(ids);
//     }
//     final profile = {
//       'userId': userId,
//       'username': username,
//       'displayName': displayName ?? username,
//       'createdAt': DateTime.now().millisecondsSinceEpoch,
//       'lastLoginAt': DateTime.now().millisecondsSinceEpoch,
//     };
//     await _store.write(key: 'u:$userId:profile', value: jsonEncode(profile));
//   }
//
//   Future<Map<String, dynamic>?> getUserProfile(String userId) async {
//     final raw = await _store.read(key: 'u:$userId:profile');
//     return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
//   }
//
//   Future<void> removeUser(String userId) async {
//     final ids = await getUserIds();
//     ids.remove(userId);
//     await _saveUserIds(ids);
//
//     final keys = [
//       'u:$userId:profile',
//       'u:$userId:pin_salt',
//       'u:$userId:pin_hash',
//       'u:$userId:pin_attempts',
//       'u:$userId:lock_until',
//       'u:$userId:biometric_store_key',
//     ];
//     for (final k in keys) {
//       await _store.delete(key: k);
//     }
//
//     try {
//       final alias = await _store.read(key: 'u:$userId:biometric_store_key');
//       if (alias != null) {
//         final storage = await BiometricStorage().getStorage(alias);
//         await storage.delete();
//       }
//     } catch (_) {}
//   }
//
//   // ====== PIN (PBKDF2) ======
//   final _pbkdf2 = Pbkdf2(
//     macAlgorithm: Hmac.sha256(),
//     iterations: 120000,
//     bits: 256,
//   );
//
//   Future<void> setPin({
//     required String userId,
//     required String pin,
//   }) async {
//     final salt = _randomBytes(16);
//     final key = await _pbkdf2.deriveKey(
//       secretKey: SecretKey(utf8.encode(pin)),
//       nonce: salt,
//     );
//     final hash = await key.extractBytes();
//     await _store.write(key: 'u:$userId:pin_salt', value: base64Encode(salt));
//     await _store.write(key: 'u:$userId:pin_hash', value: base64Encode(hash));
//     await _store.write(key: 'u:$userId:pin_attempts', value: '0');
//     await _store.delete(key: 'u:$userId:lock_until');
//   }
//
//   Future<bool> isPinConfigured(String userId) async {
//     final hashB64 = await _store.read(key: 'u:$userId:pin_hash');
//     return hashB64 != null && hashB64.isNotEmpty;
//   }
//
//   Future<bool> verifyPin({
//     required String userId,
//     required String pin,
//     int maxAttempts = 5,
//   }) async {
//     final lockUntilStr = await _store.read(key: 'u:$userId:lock_until');
//     if (lockUntilStr != null) {
//       final until = int.tryParse(lockUntilStr) ?? 0;
//       if (DateTime.now().millisecondsSinceEpoch < until) return false;
//     }
//
//     final saltB64 = await _store.read(key: 'u:$userId:pin_salt');
//     final hashB64 = await _store.read(key: 'u:$userId:pin_hash');
//     if (saltB64 == null || hashB64 == null) return false;
//
//     final salt = base64Decode(saltB64);
//     final expected = base64Decode(hashB64);
//
//     final derived = await _pbkdf2.deriveKey(
//       secretKey: SecretKey(utf8.encode(pin)),
//       nonce: salt,
//     );
//     final given = await derived.extractBytes();
//
//     final ok = _constantTimeEquals(given, expected);
//     if (ok) {
//       await _store.write(key: 'u:$userId:pin_attempts', value: '0');
//       await _store.delete(key: 'u:$userId:lock_until');
//       return true;
//     } else {
//       final attempts = int.tryParse(
//           await _store.read(key: 'u:$userId:pin_attempts') ?? '0') ??
//           0;
//       final next = attempts + 1;
//       await _store.write(key: 'u:$userId:pin_attempts', value: next.toString());
//       if (next >= maxAttempts) {
//         final backoffSec = 30 * (1 << (next - maxAttempts));
//         final until = DateTime.now().millisecondsSinceEpoch + backoffSec * 1000;
//         await _store.write(key: 'u:$userId:lock_until', value: '$until');
//       }
//       return false;
//     }
//   }
//
//   // ====== Biometric storage per user ======
//   Future<bool> enableBiometricForUser(String userId) async {
//     if (!await canCheckBiometrics()) return false;
//     final alias = 'user_$userId';
//
//     try {
//       final storage = await BiometricStorage().getStorage(
//         alias,
//         options: StorageFileInitOptions(
//           authenticationRequired: true,
//           androidBiometricOnly: true,
//         ),
//       );
//
//       final secret = base64Encode(_randomBytes(32));
//       await storage.write(secret);
//       await _store.write(key: 'u:$userId:biometric_store_key', value: alias);
//       return true;
//     } catch (e) {
//       return false;
//     }
//   }
//
//   Future<bool> biometricLogin(String userId) async {
//     try {
//       final alias = await _store.read(key: 'u:$userId:biometric_store_key');
//       if (alias == null) return false;
//       final storage = await BiometricStorage().getStorage(alias);
//       final secret = await storage.read();
//       return secret != null && secret.isNotEmpty;
//     } catch (_) {
//       return false;
//     }
//   }
//
//   // ====== Helpers ======
//   List<int> _randomBytes(int len) {
//     final rnd = Random.secure();
//     return List<int>.generate(len, (_) => rnd.nextInt(256));
//   }
//
//   bool _constantTimeEquals(List<int> a, List<int> b) {
//     if (a.length != b.length) return false;
//     var diff = 0;
//     for (var i = 0; i < a.length; i++) {
//       diff |= a[i] ^ b[i];
//     }
//     return diff == 0;
//   }
// }
// import 'dart:convert';
// import 'dart:math';
// import 'package:local_auth/local_auth.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:cryptography/cryptography.dart';
// import 'package:biometric_storage/biometric_storage.dart';
// import 'package:flutter/material.dart';
//
// /// Manages multi-user authentication: PIN (PBKDF2) + biometric (BiometricStorage).
// ///
// /// KEY DESIGN RULES:
// /// - All data is scoped per user: key = 'u:{userId}:{field}'
// /// - Logout does NOT delete any user data (see [logoutUser])
// /// - [removeUser] is the only method that wipes a user's data
// class AuthService {
//   final LocalAuthentication _localAuth = LocalAuthentication();
//   final FlutterSecureStorage _store = const FlutterSecureStorage();
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  DEVICE BIOMETRICS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<bool> canCheckBiometrics() async {
//     try {
//       final canCheck = await _localAuth.canCheckBiometrics;
//       final supported = await _localAuth.isDeviceSupported();
//       return canCheck || supported;
//     } catch (_) {
//       return false;
//     }
//   }
//
//   Future<List<BiometricType>> getAvailableBiometrics() async {
//     try {
//       return await _localAuth.getAvailableBiometrics();
//     } catch (_) {
//       return [];
//     }
//   }
//
//   Future<bool> authenticateDevice({
//     String? reason,
//     bool biometricOnly = true,
//   }) async {
//     try {
//       return await _localAuth.authenticate(
//         localizedReason: reason ?? 'Authenticate',
//         options: AuthenticationOptions(
//           stickyAuth: true,
//           biometricOnly: biometricOnly,
//           useErrorDialogs: true,
//         ),
//       );
//     } catch (_) {
//       return false;
//     }
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  USER REGISTRY
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<List<String>> getUserIds() async {
//     try {
//       final raw = await _store.read(key: 'app:users');
//       if (raw == null || raw.isEmpty) return [];
//       return List<String>.from(jsonDecode(raw));
//     } catch (e) {
//       debugPrint('[AuthService] getUserIds error: $e');
//       return [];
//     }
//   }
//
//   Future<void> _saveUserIds(List<String> ids) async {
//     await _store.write(key: 'app:users', value: jsonEncode(ids));
//   }
//
//   /// Register or update a user's basic profile (idempotent).
//   Future<void> registerUserProfile({
//     required String userId,
//     required String username,
//     String? displayName,
//   }) async {
//     final ids = await getUserIds();
//     if (!ids.contains(userId)) {
//       ids.add(userId);
//       await _saveUserIds(ids);
//       debugPrint('[AuthService] Registered new user: $userId ($username)');
//     } else {
//       debugPrint('[AuthService] Updated profile for user: $userId ($username)');
//     }
//
//     final existingRaw = await _store.read(key: 'u:$userId:profile');
//     final existing =
//     existingRaw != null ? jsonDecode(existingRaw) as Map<String, dynamic> : {};
//
//     final profile = {
//       'userId': userId,
//       'username': username,
//       'displayName': displayName ?? username,
//       'createdAt':
//       existing['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
//       'lastLoginAt': DateTime.now().millisecondsSinceEpoch,
//     };
//     await _store.write(
//         key: 'u:$userId:profile', value: jsonEncode(profile));
//   }
//
//   Future<Map<String, dynamic>?> getUserProfile(String userId) async {
//     try {
//       final raw = await _store.read(key: 'u:$userId:profile');
//       return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
//     } catch (e) {
//       debugPrint('[AuthService] getUserProfile error: $e');
//       return null;
//     }
//   }
//
//   /// Soft logout — only updates lastLogoutAt. Does NOT delete any data.
//   Future<void> logoutUser(String userId) async {
//     try {
//       final existingRaw = await _store.read(key: 'u:$userId:profile');
//       if (existingRaw == null) return;
//       final profile = jsonDecode(existingRaw) as Map<String, dynamic>;
//       profile['lastLogoutAt'] = DateTime.now().millisecondsSinceEpoch;
//       await _store.write(
//           key: 'u:$userId:profile', value: jsonEncode(profile));
//       debugPrint('[AuthService] User $userId logged out (data preserved)');
//     } catch (e) {
//       debugPrint('[AuthService] logoutUser error: $e');
//     }
//   }
//
//   /// Hard delete — removes ALL data for [userId]. Use with care.
//   Future<void> removeUser(String userId) async {
//     final ids = await getUserIds();
//     ids.remove(userId);
//     await _saveUserIds(ids);
//
//     final keys = [
//       'u:$userId:profile',
//       'u:$userId:pin_salt',
//       'u:$userId:pin_hash',
//       'u:$userId:pin_attempts',
//       'u:$userId:lock_until',
//       'u:$userId:biometric_store_key',
//       'u:$userId:access_token',
//       'u:$userId:profile_full',
//       'u:$userId:ble_queue',
//       'u:$userId:personalization',
//       'u:$userId:personalization_dirty',
//     ];
//     for (final k in keys) {
//       await _store.delete(key: k);
//     }
//
//     try {
//       final alias = await _store.read(key: 'u:$userId:biometric_store_key');
//       if (alias != null) {
//         final storage = await BiometricStorage().getStorage(alias);
//         await storage.delete();
//       }
//     } catch (_) {}
//
//     debugPrint('[AuthService] User $userId and all data removed');
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PIN (PBKDF2-SHA256)
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   final _pbkdf2 = Pbkdf2(
//     macAlgorithm: Hmac.sha256(),
//     iterations: 120000,
//     bits: 256,
//   );
//
//   Future<void> setPin({
//     required String userId,
//     required String pin,
//   }) async {
//     final salt = _randomBytes(16);
//     final key = await _pbkdf2.deriveKey(
//       secretKey: SecretKey(utf8.encode(pin)),
//       nonce: salt,
//     );
//     final hash = await key.extractBytes();
//     await _store.write(
//         key: 'u:$userId:pin_salt', value: base64Encode(salt));
//     await _store.write(
//         key: 'u:$userId:pin_hash', value: base64Encode(hash));
//     await _store.write(key: 'u:$userId:pin_attempts', value: '0');
//     await _store.delete(key: 'u:$userId:lock_until');
//     debugPrint('[AuthService] PIN set for user=$userId');
//   }
//
//   Future<bool> isPinConfigured(String userId) async {
//     try {
//       final hashB64 = await _store.read(key: 'u:$userId:pin_hash');
//       final configured = hashB64 != null && hashB64.isNotEmpty;
//       debugPrint('[AuthService] isPinConfigured($userId) → $configured');
//       return configured;
//     } catch (e) {
//       debugPrint('[AuthService] isPinConfigured error: $e');
//       return false;
//     }
//   }
//
//   Future<bool> verifyPin({
//     required String userId,
//     required String pin,
//     int maxAttempts = 5,
//   }) async {
//     // Check lockout
//     final lockUntilStr =
//     await _store.read(key: 'u:$userId:lock_until');
//     if (lockUntilStr != null) {
//       final until = int.tryParse(lockUntilStr) ?? 0;
//       if (DateTime.now().millisecondsSinceEpoch < until) {
//         final remaining =
//             (until - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
//         debugPrint('[AuthService] PIN locked for ${remaining}s (user=$userId)');
//         return false;
//       }
//     }
//
//     final saltB64 = await _store.read(key: 'u:$userId:pin_salt');
//     final hashB64 = await _store.read(key: 'u:$userId:pin_hash');
//     if (saltB64 == null || hashB64 == null) {
//       debugPrint('[AuthService] PIN not configured for user=$userId');
//       return false;
//     }
//
//     final salt = base64Decode(saltB64);
//     final expected = base64Decode(hashB64);
//
//     final derived = await _pbkdf2.deriveKey(
//       secretKey: SecretKey(utf8.encode(pin)),
//       nonce: salt,
//     );
//     final given = await derived.extractBytes();
//     final ok = _constantTimeEquals(given, expected);
//
//     if (ok) {
//       await _store.write(key: 'u:$userId:pin_attempts', value: '0');
//       await _store.delete(key: 'u:$userId:lock_until');
//       debugPrint('[AuthService] PIN verified ✓ (user=$userId)');
//       return true;
//     } else {
//       final attempts = int.tryParse(
//           await _store.read(key: 'u:$userId:pin_attempts') ?? '0') ??
//           0;
//       final next = attempts + 1;
//       await _store.write(
//           key: 'u:$userId:pin_attempts', value: next.toString());
//
//       if (next >= maxAttempts) {
//         final backoffSec = 30 * (1 << (next - maxAttempts));
//         final until =
//             DateTime.now().millisecondsSinceEpoch + backoffSec * 1000;
//         await _store.write(
//             key: 'u:$userId:lock_until', value: '$until');
//         debugPrint(
//             '[AuthService] PIN locked for ${backoffSec}s after $next failures');
//       } else {
//         debugPrint('[AuthService] PIN wrong ($next/$maxAttempts) user=$userId');
//       }
//       return false;
//     }
//   }
//
//   /// Remaining lockout seconds, or 0 if not locked.
//   Future<int> pinLockoutRemainingSeconds(String userId) async {
//     final s = await _store.read(key: 'u:$userId:lock_until');
//     if (s == null) return 0;
//     final until = int.tryParse(s) ?? 0;
//     final remaining =
//         (until - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
//     return remaining > 0 ? remaining : 0;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  BIOMETRIC STORAGE
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<bool> isBiometricEnabled(String userId) async {
//     try {
//       final alias =
//       await _store.read(key: 'u:$userId:biometric_store_key');
//       final enabled = alias != null && alias.isNotEmpty;
//       debugPrint('[AuthService] isBiometricEnabled($userId) → $enabled');
//       return enabled;
//     } catch (_) {
//       return false;
//     }
//   }
//
//   Future<bool> enableBiometricForUser(String userId) async {
//     if (!await canCheckBiometrics()) {
//       debugPrint('[AuthService] Biometrics not available on device');
//       return false;
//     }
//     final alias = 'user_$userId';
//
//     try {
//       final storage = await BiometricStorage().getStorage(
//         alias,
//         options: StorageFileInitOptions(
//           authenticationRequired: true,
//           androidBiometricOnly: true,
//         ),
//       );
//
//       final secret = base64Encode(_randomBytes(32));
//       await storage.write(secret);
//       await _store.write(
//           key: 'u:$userId:biometric_store_key', value: alias);
//       debugPrint('[AuthService] Biometric enabled for user=$userId');
//       return true;
//     } catch (e) {
//       debugPrint('[AuthService] enableBiometricForUser error: $e');
//       return false;
//     }
//   }
//
//   Future<bool> biometricLogin(String userId) async {
//     try {
//       final alias =
//       await _store.read(key: 'u:$userId:biometric_store_key');
//       if (alias == null) {
//         debugPrint(
//             '[AuthService] No biometric alias stored for user=$userId');
//         return false;
//       }
//       final storage = await BiometricStorage().getStorage(alias);
//       final secret = await storage.read();
//       final ok = secret != null && secret.isNotEmpty;
//       debugPrint('[AuthService] biometricLogin($userId) → $ok');
//       return ok;
//     } catch (e) {
//       debugPrint('[AuthService] biometricLogin error: $e');
//       return false;
//     }
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  ACCESS TOKEN MANAGEMENT
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> saveAccessToken(String userId, String token) async {
//     await _store.write(key: 'u:$userId:access_token', value: token);
//     debugPrint('[AuthService] Access token saved for user=$userId');
//   }
//
//   Future<String?> getAccessToken(String userId) async {
//     return _store.read(key: 'u:$userId:access_token');
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  DEBUG DUMP
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   /// Print a full debug dump for all registered users.
//   Future<void> debugDumpAll() async {
//     final ids = await getUserIds();
//     debugPrint('══════════════════════════════════════════════');
//     debugPrint('[DEBUG] AuthService dump — ${ids.length} user(s)');
//     for (final uid in ids) {
//       final profile = await getUserProfile(uid);
//       final hasPin = await isPinConfigured(uid);
//       final biometric = await isBiometricEnabled(uid);
//       final hasToken =
//           (await getAccessToken(uid)) != null;
//       final lockSecs = await pinLockoutRemainingSeconds(uid);
//       debugPrint('  ── user: $uid ──────────────────────────');
//       debugPrint('     username  : ${profile?['username']}');
//       debugPrint('     hasPin    : $hasPin');
//       debugPrint('     biometric : $biometric');
//       debugPrint('     hasToken  : $hasToken');
//       if (lockSecs > 0) {
//         debugPrint('     ⚠ PIN LOCKED for ${lockSecs}s');
//       }
//     }
//     debugPrint('══════════════════════════════════════════════');
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PRIVATE HELPERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   List<int> _randomBytes(int len) {
//     final rnd = Random.secure();
//     return List<int>.generate(len, (_) => rnd.nextInt(256));
//   }
//
//   bool _constantTimeEquals(List<int> a, List<int> b) {
//     if (a.length != b.length) return false;
//     var diff = 0;
//     for (var i = 0; i < a.length; i++) {
//       diff |= a[i] ^ b[i];
//     }
//     return diff == 0;
//   }
// }


import 'dart:convert';
import 'dart:math';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cryptography/cryptography.dart';
import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter/material.dart';

/// Manages multi-user authentication: PIN (PBKDF2) + biometric (BiometricStorage).
///
/// KEY DESIGN RULES:
/// - All data is scoped per user: key = 'u:{userId}:{field}'
/// - Logout does NOT delete any user data (see [logoutUser])
/// - [removeUser] is the only method that wipes a user's data
///
/// STORAGE BACKEND:
/// Uses Android Keystore (NOT encryptedSharedPreferences) so that calling
/// SharedPreferences.clear() on logout never touches this data.
class AuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();

  // ── Consistent storage options across all instances ──────────────────────────
  // Do NOT use encryptedSharedPreferences:true — that backend is backed by
  // SharedPreferences and gets wiped when the app calls prefs.clear().
  // The default (Android Keystore / iOS Keychain) survives prefs.clear().
  static const _secureStorageOptions = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: false, // ← Keystore backend, not prefs
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  FlutterSecureStorage get _store => _secureStorageOptions;

  // ═══════════════════════════════════════════════════════════════════════════
  //  DEVICE BIOMETRICS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<bool> canCheckBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final supported = await _localAuth.isDeviceSupported();
      return canCheck || supported;
    } catch (_) {
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  Future<bool> authenticateDevice({
    String? reason,
    bool biometricOnly = true,
  }) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason ?? 'Authenticate',
        options: AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: biometricOnly,
          useErrorDialogs: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  USER REGISTRY
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<String>> getUserIds() async {
    try {
      final raw = await _store.read(key: 'app:users');
      if (raw == null || raw.isEmpty) return [];
      return List<String>.from(jsonDecode(raw));
    } catch (e) {
      debugPrint('[AuthService] getUserIds error: $e');
      return [];
    }
  }

  Future<void> _saveUserIds(List<String> ids) async {
    await _store.write(key: 'app:users', value: jsonEncode(ids));
  }

  /// Register or update a user's basic profile (idempotent).
  Future<void> registerUserProfile({
    required String userId,
    required String username,
    String? displayName,
  }) async {
    final ids = await getUserIds();
    if (!ids.contains(userId)) {
      ids.add(userId);
      await _saveUserIds(ids);
      debugPrint('[AuthService] Registered new user: $userId ($username)');
    } else {
      debugPrint('[AuthService] Updated profile for user: $userId ($username)');
    }

    final existingRaw = await _store.read(key: 'u:$userId:profile');
    final existing = existingRaw != null
        ? jsonDecode(existingRaw) as Map<String, dynamic>
        : <String, dynamic>{};

    final profile = {
      'userId': userId,
      'username': username,
      'displayName': displayName ?? username,
      'createdAt':
      existing['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      'lastLoginAt': DateTime.now().millisecondsSinceEpoch,
    };
    await _store.write(
        key: 'u:$userId:profile', value: jsonEncode(profile));
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final raw = await _store.read(key: 'u:$userId:profile');
      return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AuthService] getUserProfile error: $e');
      return null;
    }
  }

  /// Soft logout — only updates lastLogoutAt. Does NOT delete any data.
  Future<void> logoutUser(String userId) async {
    try {
      final existingRaw = await _store.read(key: 'u:$userId:profile');
      if (existingRaw == null) return;
      final profile = jsonDecode(existingRaw) as Map<String, dynamic>;
      profile['lastLogoutAt'] = DateTime.now().millisecondsSinceEpoch;
      await _store.write(
          key: 'u:$userId:profile', value: jsonEncode(profile));
      debugPrint('[AuthService] User $userId logged out (all data preserved)');
    } catch (e) {
      debugPrint('[AuthService] logoutUser error: $e');
    }
  }

  /// Hard delete — removes ALL data for [userId]. Use with care.
  Future<void> removeUser(String userId) async {
    final ids = await getUserIds();
    ids.remove(userId);
    await _saveUserIds(ids);

    final keys = [
      'u:$userId:profile',
      'u:$userId:pin_salt',
      'u:$userId:pin_hash',
      'u:$userId:pin_attempts',
      'u:$userId:lock_until',
      'u:$userId:biometric_store_key',
      'u:$userId:access_token',
      'u:$userId:profile_full',
      'u:$userId:ble_logs',
      'u:$userId:personalization',
      'u:$userId:personalization_dirty',
    ];
    for (final k in keys) {
      await _store.delete(key: k);
    }

    try {
      final alias = await _store.read(key: 'u:$userId:biometric_store_key');
      if (alias != null) {
        final storage = await BiometricStorage().getStorage(alias);
        await storage.delete();
      }
    } catch (_) {}

    debugPrint('[AuthService] User $userId and all data removed');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PIN (PBKDF2-SHA256)
  // ═══════════════════════════════════════════════════════════════════════════

  final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 120000,
    bits: 256,
  );

  Future<void> setPin({
    required String userId,
    required String pin,
  }) async {
    final salt = _randomBytes(16);
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    final hash = await key.extractBytes();
    await _store.write(
        key: 'u:$userId:pin_salt', value: base64Encode(salt));
    await _store.write(
        key: 'u:$userId:pin_hash', value: base64Encode(hash));
    await _store.write(key: 'u:$userId:pin_attempts', value: '0');
    await _store.delete(key: 'u:$userId:lock_until');
    debugPrint('[AuthService] PIN set for user=$userId');
  }

  Future<bool> isPinConfigured(String userId) async {
    try {
      final hashB64 = await _store.read(key: 'u:$userId:pin_hash');
      final configured = hashB64 != null && hashB64.isNotEmpty;
      debugPrint('[AuthService] isPinConfigured($userId) → $configured');
      return configured;
    } catch (e) {
      debugPrint('[AuthService] isPinConfigured error: $e');
      return false;
    }
  }

  Future<bool> verifyPin({
    required String userId,
    required String pin,
    int maxAttempts = 5,
  }) async {
    // Check lockout
    final lockUntilStr = await _store.read(key: 'u:$userId:lock_until');
    if (lockUntilStr != null) {
      final until = int.tryParse(lockUntilStr) ?? 0;
      if (DateTime.now().millisecondsSinceEpoch < until) {
        final remaining =
            (until - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
        debugPrint('[AuthService] PIN locked for ${remaining}s (user=$userId)');
        return false;
      }
    }

    final saltB64 = await _store.read(key: 'u:$userId:pin_salt');
    final hashB64 = await _store.read(key: 'u:$userId:pin_hash');
    if (saltB64 == null || hashB64 == null) {
      debugPrint('[AuthService] PIN not configured for user=$userId');
      return false;
    }

    final salt = base64Decode(saltB64);
    final expected = base64Decode(hashB64);

    final derived = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    final given = await derived.extractBytes();
    final ok = _constantTimeEquals(given, expected);

    if (ok) {
      await _store.write(key: 'u:$userId:pin_attempts', value: '0');
      await _store.delete(key: 'u:$userId:lock_until');
      debugPrint('[AuthService] PIN verified ✓ (user=$userId)');
      return true;
    } else {
      final attempts = int.tryParse(
          await _store.read(key: 'u:$userId:pin_attempts') ?? '0') ??
          0;
      final next = attempts + 1;
      await _store.write(
          key: 'u:$userId:pin_attempts', value: next.toString());
      if (next >= maxAttempts) {
        final backoffSec = 30 * (1 << (next - maxAttempts));
        final until =
            DateTime.now().millisecondsSinceEpoch + backoffSec * 1000;
        await _store.write(
            key: 'u:$userId:lock_until', value: '$until');
        debugPrint(
            '[AuthService] PIN locked for ${backoffSec}s after $next failures');
      } else {
        debugPrint(
            '[AuthService] PIN wrong ($next/$maxAttempts) user=$userId');
      }
      return false;
    }
  }

  /// Remaining lockout seconds, or 0 if not locked.
  Future<int> pinLockoutRemainingSeconds(String userId) async {
    final s = await _store.read(key: 'u:$userId:lock_until');
    if (s == null) return 0;
    final until = int.tryParse(s) ?? 0;
    final remaining =
        (until - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
    return remaining > 0 ? remaining : 0;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  BIOMETRIC STORAGE
  // ═══════════════════════════════════════════════════════════════════════════

  Future<bool> isBiometricEnabled(String userId) async {
    try {
      final alias = await _store.read(key: 'u:$userId:biometric_store_key');
      final enabled = alias != null && alias.isNotEmpty;
      debugPrint('[AuthService] isBiometricEnabled($userId) → $enabled');
      return enabled;
    } catch (_) {
      return false;
    }
  }

  Future<bool> enableBiometricForUser(String userId) async {
    if (!await canCheckBiometrics()) {
      debugPrint('[AuthService] Biometrics not available on device');
      return false;
    }
    final alias = 'user_$userId';
    try {
      final storage = await BiometricStorage().getStorage(
        alias,
        options: StorageFileInitOptions(
          authenticationRequired: true,
          androidBiometricOnly: true,
        ),
      );
      final secret = base64Encode(_randomBytes(32));
      await storage.write(secret);
      await _store.write(
          key: 'u:$userId:biometric_store_key', value: alias);
      debugPrint('[AuthService] Biometric enabled for user=$userId');
      return true;
    } catch (e) {
      debugPrint('[AuthService] enableBiometricForUser error: $e');
      return false;
    }
  }

  Future<bool> biometricLogin(String userId) async {
    try {
      final alias =
      await _store.read(key: 'u:$userId:biometric_store_key');
      if (alias == null) {
        debugPrint(
            '[AuthService] No biometric alias stored for user=$userId');
        return false;
      }
      final storage = await BiometricStorage().getStorage(alias);
      final secret = await storage.read();
      final ok = secret != null && secret.isNotEmpty;
      debugPrint('[AuthService] biometricLogin($userId) → $ok');
      return ok;
    } catch (e) {
      debugPrint('[AuthService] biometricLogin error: $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  ACCESS TOKEN MANAGEMENT
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> saveAccessToken(String userId, String token) async {
    await _store.write(key: 'u:$userId:access_token', value: token);
    debugPrint('[AuthService] Access token saved for user=$userId');
  }

  Future<String?> getAccessToken(String userId) async {
    return _store.read(key: 'u:$userId:access_token');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  DEBUG DUMP
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> debugDumpAll() async {
    final ids = await getUserIds();
    debugPrint('══════════════════════════════════════════════');
    debugPrint('[DEBUG] AuthService dump — ${ids.length} user(s)');
    for (final uid in ids) {
      final profile = await getUserProfile(uid);
      final hasPin = await isPinConfigured(uid);
      final biometric = await isBiometricEnabled(uid);
      final hasToken = (await getAccessToken(uid)) != null;
      final lockSecs = await pinLockoutRemainingSeconds(uid);
      debugPrint('  ── user: $uid ──────────────────────────');
      debugPrint('     username  : ${profile?['username']}');
      debugPrint('     hasPin    : $hasPin');
      debugPrint('     biometric : $biometric');
      debugPrint('     hasToken  : $hasToken');
      if (lockSecs > 0) {
        debugPrint('     ⚠ PIN LOCKED for ${lockSecs}s');
      }
    }
    debugPrint('══════════════════════════════════════════════');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PRIVATE HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  List<int> _randomBytes(int len) {
    final rnd = Random.secure();
    return List<int>.generate(len, (_) => rnd.nextInt(256));
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}