








// import 'dart:convert';
// import 'dart:async';
// import 'dart:io';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:http/http.dart' as http;
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
//
// // ✅ NEW: Import AuthService and BiometricSetupScreen
//
//
//
// import 'package:smart_seat_solutions/Services/config.dart';
// import 'package:smart_seat_solutions/authentication/biometric_authentication/biometric_setup_screen.dart';
// import 'package:smart_seat_solutions/components/dashboard_screen.dart';
// import 'package:smart_seat_solutions/widgets/glowing_icon.dart';
// import 'package:smart_seat_solutions/widgets/input_field.dart';
//
// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});
//
//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }
//
// class _LoginScreenState extends State<LoginScreen> {
//   final _usernameCtrl = TextEditingController();
//   final _passCtrl = TextEditingController();
//   bool _obscure = true;
//
//   final AuthService _auth = AuthService(); // ✅ NEW
//
//   Future<void> loginUser(BuildContext context) async {
//     try {
//       final response = await http
//           .post(
//         Uri.parse(ApiConstants.login),
//         headers: <String, String>{
//           'Content-Type': 'application/json',
//         },
//         body: jsonEncode(<String, String>{
//           'username': _usernameCtrl.text.trim(),
//           'password': _passCtrl.text.trim(),
//         }),
//       )
//           .timeout(const Duration(seconds: 15));
//
//       if (response.statusCode == 200) {
//         final Map<String, dynamic> responseBody = jsonDecode(response.body);
//         final String accessToken = responseBody['JWT_token'];
//
//         // Decode JWT
//         final Map<String, dynamic> claims = decodeJWT(accessToken);
//
//         // Pull essentials from JWT (with fallbacks)
//         final int userIdInt = claims['user_id'] is int
//             ? claims['user_id']
//             : int.tryParse('${claims['user_id']}') ?? 0;
//         final String uid = userIdInt.toString();
//         final String role = '${claims['role'] ?? ''}';
//         // If JWT doesn't include username, fall back to typed value
//         final String username = '${claims['username'] ?? _usernameCtrl.text.trim()}';
//
//         final int expTimestamp = claims['exp'] is int
//             ? claims['exp']
//             : int.tryParse('${claims['exp']}') ?? 0;
//         final DateTime expirationDateTime =
//         DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000, isUtc: false);
//
//         // Persist token/session info (as you had)
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setString('accessToken', accessToken);
//
// // ALSO save it to secure storage for offline restore
//         await const FlutterSecureStorage().write(
//           key: 'u:$uid:access_token',
//           value: accessToken,
//         );
//
//         await prefs.setString('role', role);
//         await prefs.setInt('userId', userIdInt);
//         await prefs.setString('expirationDateTime', expirationDateTime.toIso8601String());
//
//         // ✅ Register/update local user profile for offline unlock (idempotent)
//         await _auth.registerUserProfile(
//           userId: uid,
//           username: username,
//         );
//
//         // ✅ Decide next screen:
//         // If the user already set up PIN on this device → go straight to Dashboard.
//         // Otherwise → go to BiometricSetupScreen for PIN (+ optional biometrics) setup.
//         final bool hasPin = await _auth.isPinConfigured(uid);
//
//         if (!mounted) return;
//
//         if (hasPin) {
//           // User already configured PIN locally → Dashboard
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Welcome back!')),
//           );
//           Navigator.pushReplacement(
//             context,
//             MaterialPageRoute(builder: (_) => const DashboardScreen()),
//           );
//         } else {
//           // First-time local setup → PIN/Biometric setup
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Login successful. Let’s secure your app.')),
//           );
//           Navigator.pushReplacement(
//             context,
//             MaterialPageRoute(
//               builder: (_) => BiometricSetupScreen(
//                 userId: uid,
//                 username: username,
//               ),
//             ),
//           );
//         }
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Login failed. Please check your credentials.')),
//         );
//       }
//     } on TimeoutException {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Server is not responding. Please try again later.')),
//       );
//     } on SocketException {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Could not connect to server. Please try again later.')),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Error: $e')),
//       );
//     }
//   }
//
//   /// Decode JWT token
//   Map<String, dynamic> decodeJWT(String token) {
//     final parts = token.split('.');
//     if (parts.length != 3) {
//       throw const FormatException('Invalid JWT');
//     }
//     final payload = parts[1];
//     final decodedPayload = _urlDecode(payload);
//     return jsonDecode(decodedPayload);
//   }
//
//   /// Helper: Base64URL decode
//   String _urlDecode(String input) {
//     String output = input.replaceAll('-', '+').replaceAll('_', '/');
//     while (output.length % 4 != 0) {
//       output += '=';
//     }
//     return utf8.decode(base64.decode(output));
//   }
//
//   @override
//   void dispose() {
//     _usernameCtrl.dispose();
//     _passCtrl.dispose();
//     super.dispose();
//   }
//
//   // ====== SIGN UP FUNCTIONALITY (unchanged, kept as-is) ======
//
//   Future<void> showSignUpDialog(BuildContext context) async {
//     final _signupFormKey = GlobalKey<FormState>();
//     final _suName = TextEditingController();
//     final _suUsername = TextEditingController();
//     final _suEmail = TextEditingController();
//     final _suPassword = TextEditingController();
//     final _suConfirmPassword = TextEditingController();
//     final _suRole = TextEditingController();
//     final _suAge = TextEditingController();
//     final _suGender = TextEditingController();
//     bool _obscureSu = true;
//     bool _obscureConfirm = true;
//
//     await showDialog(
//       context: context,
//       builder: (context) {
//         return StatefulBuilder(
//           builder: (context, setState) {
//             return AlertDialog(
//               backgroundColor: const Color(0xFF0C2438),
//               title: const Text('Sign Up', style: TextStyle(color: Colors.white)),
//               content: SingleChildScrollView(
//                 child: Form(
//                   key: _signupFormKey,
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       TextFormField(
//                         controller: _suName,
//                         decoration: const InputDecoration(
//                           labelText: 'Name',
//                           labelStyle: TextStyle(color: Colors.white70),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         validator: (value) =>
//                         value == null || value.isEmpty ? 'Enter Your name' : null,
//                       ),
//                       TextFormField(
//                         controller: _suEmail,
//                         decoration: const InputDecoration(
//                           labelText: 'Email',
//                           labelStyle: TextStyle(color: Colors.white70),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         keyboardType: TextInputType.emailAddress,
//                         validator: (value) =>
//                         value == null || value.isEmpty ? 'Enter email' : null,
//                       ),
//                       TextFormField(
//                         controller: _suUsername,
//                         decoration: const InputDecoration(
//                           labelText: 'Username',
//                           labelStyle: TextStyle(color: Colors.white70),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         validator: (value) =>
//                         value == null || value.isEmpty ? 'Enter username' : null,
//                       ),
//                       TextFormField(
//                         controller: _suPassword,
//                         obscureText: _obscureSu,
//                         decoration: InputDecoration(
//                           labelText: 'Password',
//                           labelStyle: const TextStyle(color: Colors.white70),
//                           suffixIcon: IconButton(
//                             icon: Icon(
//                               _obscureSu ? Icons.visibility_off : Icons.visibility,
//                               color: Colors.white54,
//                             ),
//                             onPressed: () {
//                               setState(() {
//                                 _obscureSu = !_obscureSu;
//                               });
//                             },
//                           ),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         validator: (value) => value == null || value.length < 6
//                             ? 'Password must be at least 6 characters'
//                             : null,
//                       ),
//                       TextFormField(
//                         controller: _suConfirmPassword,
//                         obscureText: _obscureConfirm,
//                         decoration: InputDecoration(
//                           labelText: 'Confirm Password',
//                           labelStyle: const TextStyle(color: Colors.white70),
//                           suffixIcon: IconButton(
//                             icon: Icon(
//                               _obscureConfirm ? Icons.visibility_off : Icons.visibility,
//                               color: Colors.white54,
//                             ),
//                             onPressed: () {
//                               setState(() {
//                                 _obscureConfirm = !_obscureConfirm;
//                               });
//                             },
//                           ),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         validator: (value) =>
//                         value != _suPassword.text ? 'Passwords do not match' : null,
//                       ),
//                       TextFormField(
//                         controller: _suRole,
//                         decoration: const InputDecoration(
//                           labelText: 'Role',
//                           labelStyle: TextStyle(color: Colors.white70),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         validator: (value) =>
//                         value == null || value.isEmpty ? 'Enter role' : null,
//                       ),
//                       TextFormField(
//                         controller: _suAge,
//                         decoration: const InputDecoration(
//                           labelText: 'Age',
//                           labelStyle: TextStyle(color: Colors.white70),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         keyboardType: TextInputType.number,
//                         validator: (value) =>
//                         value == null || value.isEmpty ? 'Enter age' : null,
//                       ),
//                       TextFormField(
//                         controller: _suGender,
//                         decoration: const InputDecoration(
//                           labelText: 'Gender',
//                           labelStyle: TextStyle(color: Colors.white70),
//                         ),
//                         style: const TextStyle(color: Colors.white),
//                         validator: (value) =>
//                         value == null || value.isEmpty ? 'Enter gender' : null,
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () {
//                     Navigator.pop(context);
//                   },
//                   child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
//                 ),
//                 ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF6DA7FF),
//                   ),
//                   onPressed: () async {
//                     if (_signupFormKey.currentState!.validate()) {
//                       final created = await registerUser(
//                         context,
//                         name: _suName.text.trim(),
//                         username: _suUsername.text.trim(),
//                         email: _suEmail.text.trim(),
//                         password: _suPassword.text.trim(),
//                         role: _suRole.text.trim(),
//                         age: _suAge.text.trim(),
//                         gender: _suGender.text.trim(),
//                       );
//                       if (created && mounted) {
//                         Navigator.pop(context);
//                       }
//                     }
//                   },
//                   child: const Text('Sign Up', style: TextStyle(color: Colors.white)),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }
//
//   Future<String?> getAccessToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     final String? accessToken = prefs.getString('accessToken') ?? '';
//     return accessToken;
//   }
//
//   Future<bool> registerUser(
//       BuildContext context, {
//         required String name,
//         required String username,
//         required String email,
//         required String password,
//         required String role,
//         required String age,
//         required String gender,
//       }) async {
//     final String apiUrl = ApiConstants.addUser;
//
//     try {
//       final response = await http
//           .post(
//         Uri.parse(apiUrl),
//         headers: <String, String>{
//           'Content-Type': 'application/json',
//         },
//         body: jsonEncode({
//           'name': name,
//           'username': username,
//           'email': email,
//           'password': password,
//           'role': role,
//           'age': age,
//           'gender': gender,
//         }),
//       )
//           .timeout(const Duration(seconds: 15));
//
//       if (response.statusCode == 200 || response.statusCode == 201) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Registration successful, you can login now.')),
//         );
//         return true;
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Sign Up failed: ${response.body}')),
//         );
//         return false;
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Error: $e')),
//       );
//       return false;
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.transparent,
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [Color(0xFF0F1A2B), Color(0xFF0C2438)],
//           ),
//         ),
//         child: Stack(
//           alignment: Alignment.center,
//           children: [
//             Positioned.fill(
//               child: DecoratedBox(
//                 decoration: BoxDecoration(
//                   gradient: RadialGradient(
//                     center: const Alignment(0, -0.6),
//                     radius: 1.2,
//                     colors: [Colors.white12, Colors.transparent],
//                   ),
//                 ),
//               ),
//             ),
//             SingleChildScrollView(
//               physics: const BouncingScrollPhysics(),
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 34),
//                 child: Column(
//                   children: [
//                     const SizedBox(height: 80),
//                     GlowingIcon(isDark: true),
//                     const SizedBox(height: 12),
//                     const Text(
//                       'SmartSeat',
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 22,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     const SizedBox(height: 40),
//                     const Align(
//                       alignment: Alignment.centerLeft,
//                       child: Text(
//                         'Username',
//                         style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
//                       ),
//                     ),
//                     const SizedBox(height: 8),
//                     InputField(
//                       controller: _usernameCtrl,
//                       hint: 'Enter your username',
//                       prefix: Icons.person_outline,
//                       isDark: true,
//                     ),
//                     const SizedBox(height: 18),
//                     const Align(
//                       alignment: Alignment.centerLeft,
//                       child: Text(
//                         'Password',
//                         style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
//                       ),
//                     ),
//                     const SizedBox(height: 8),
//                     InputField(
//                       controller: _passCtrl,
//                       hint: 'Enter your password',
//                       prefix: Icons.lock_outline,
//                       obscureText: _obscure,
//                       suffix: IconButton(
//                         splashRadius: 20,
//                         icon: Icon(
//                           _obscure ? Icons.visibility_off : Icons.visibility,
//                           color: Colors.white60,
//                           size: 20,
//                         ),
//                         onPressed: () => setState(() => _obscure = !_obscure),
//                       ),
//                       isDark: true,
//                     ),
//                     const SizedBox(height: 30),
//                     SizedBox(
//                       width: double.infinity,
//                       height: 50,
//                       child: ElevatedButton(
//                         onPressed: () {
//                           // Basic input validation (optional)
//                           if (_usernameCtrl.text.trim().isEmpty ||
//                               _passCtrl.text.trim().isEmpty) {
//                             ScaffoldMessenger.of(context).showSnackBar(
//                               const SnackBar(content: Text('Please enter username and password')),
//                             );
//                             return;
//                           }
//                           loginUser(context);
//                         },
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: const Color(0xFF6DA7FF),
//                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//                           elevation: 6,
//                         ),
//                         child: const Text(
//                           'Login',
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                             color: Colors.white,
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(height: 20),
//                     TextButton(
//                       onPressed: () {},
//                       child: const Text('Forgot Password?', style: TextStyle(color: Colors.white60)),
//                     ),
//                     const SizedBox(height: 6),
//                     GestureDetector(
//                       onTap: () => showSignUpDialog(context),
//                       child: const Text('Sign Up', style: TextStyle(color: Colors.white60)),
//                     ),
//                     const SizedBox(height: 34),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
import 'package:smart_seat_solutions/Services/config.dart';
import 'package:smart_seat_solutions/authentication/biometric_authentication/biometric_setup_screen.dart';
import 'package:smart_seat_solutions/components/dashboard_screen.dart';
import 'package:smart_seat_solutions/widgets/glowing_icon.dart';
import 'package:smart_seat_solutions/widgets/input_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _isLoggingIn = false;

  final AuthService _auth = AuthService();
  final FlutterSecureStorage _store = const FlutterSecureStorage();

  // ──────────────────────────────────────────────────────────────────────────

  Future<void> loginUser(BuildContext context) async {
    if (_isLoggingIn) return;
    setState(() => _isLoggingIn = true);

    try {
      final response = await http
          .post(
        Uri.parse(ApiConstants.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': _usernameCtrl.text.trim(),
          'password': _passCtrl.text.trim(),
        }),
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseBody = jsonDecode(response.body);
        final String accessToken = responseBody['JWT_token'];

        final Map<String, dynamic> claims = _decodeJWT(accessToken);

        final int userIdInt = claims['user_id'] is int
            ? claims['user_id']
            : int.tryParse('${claims['user_id']}') ?? 0;
        final String uid = userIdInt.toString();
        final String role = '${claims['role'] ?? ''}';
        final String username =
            '${claims['username'] ?? _usernameCtrl.text.trim()}';

        final int expTimestamp = claims['exp'] is int
            ? claims['exp']
            : int.tryParse('${claims['exp']}') ?? 0;
        final DateTime expirationDateTime =
        DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000,
            isUtc: false);

        // ── Persist session to SharedPreferences ────────────────────────────
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('accessToken', accessToken);
        await prefs.setString('role', role);
        await prefs.setInt('userId', userIdInt);
        await prefs.setString(
            'expirationDateTime', expirationDateTime.toIso8601String());

        // ── Persist token to secure storage (per-user, survives logout) ─────
        await _auth.saveAccessToken(uid, accessToken);

        // ── Mark last user for offline recovery ─────────────────────────────
        await _store.write(key: 'app:last_user_id', value: uid);

        // ── Register or update user profile ─────────────────────────────────
        await _auth.registerUserProfile(userId: uid, username: username);

        // ── Debug dump ───────────────────────────────────────────────────────
        await _auth.debugDumpAll();

        if (!mounted) return;

        final bool hasPin = await _auth.isPinConfigured(uid);

        if (hasPin) {
          debugPrint('[Login] PIN already configured → Dashboard');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Welcome back!')),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          );
        } else {
          debugPrint('[Login] No PIN yet → BiometricSetupScreen');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("Login successful. Let's secure your app.")),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => BiometricSetupScreen(
                userId: uid,
                username: username,
              ),
            ),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Login failed. Please check your credentials.')),
        );
      }
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
            Text('Server is not responding. Please try again later.')),
      );
    } on SocketException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Could not connect to server. Please try again later.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoggingIn = false);
    }
  }

  // ── JWT helpers ─────────────────────────────────────────────────────────────

  Map<String, dynamic> _decodeJWT(String token) {
    final parts = token.split('.');
    if (parts.length != 3) throw const FormatException('Invalid JWT');
    return jsonDecode(_urlDecode(parts[1]));
  }

  String _urlDecode(String input) {
    String output = input.replaceAll('-', '+').replaceAll('_', '/');
    while (output.length % 4 != 0) output += '=';
    return utf8.decode(base64.decode(output));
  }

  // ── Sign-up dialog (unchanged logic, kept intact) ───────────────────────────

  Future<void> showSignUpDialog(BuildContext context) async {
    final _signupFormKey = GlobalKey<FormState>();
    final _suName = TextEditingController();
    final _suUsername = TextEditingController();
    final _suEmail = TextEditingController();
    final _suPassword = TextEditingController();
    final _suConfirmPassword = TextEditingController();
    final _suRole = TextEditingController();
    final _suAge = TextEditingController();
    final _suGender = TextEditingController();
    bool _obscureSu = true;
    bool _obscureConfirm = true;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0C2438),
              title: const Text('Sign Up',
                  style: TextStyle(color: Colors.white)),
              content: SingleChildScrollView(
                child: Form(
                  key: _signupFormKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSignupField(_suName, 'Name',
                          validator: (v) => v!.isEmpty ? 'Enter name' : null),
                      _buildSignupField(_suEmail, 'Email',
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) =>
                          v!.isEmpty ? 'Enter email' : null),
                      _buildSignupField(_suUsername, 'Username',
                          validator: (v) =>
                          v!.isEmpty ? 'Enter username' : null),
                      TextFormField(
                        controller: _suPassword,
                        obscureText: _obscureSu,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          labelStyle:
                          const TextStyle(color: Colors.white70),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureSu
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.white54,
                            ),
                            onPressed: () =>
                                setState(() => _obscureSu = !_obscureSu),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        validator: (v) => (v ?? '').length < 6
                            ? 'Minimum 6 characters'
                            : null,
                      ),
                      TextFormField(
                        controller: _suConfirmPassword,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          labelStyle:
                          const TextStyle(color: Colors.white70),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.white54,
                            ),
                            onPressed: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        validator: (v) =>
                        v != _suPassword.text
                            ? 'Passwords do not match'
                            : null,
                      ),
                      _buildSignupField(_suRole, 'Role',
                          validator: (v) =>
                          v!.isEmpty ? 'Enter role' : null),
                      _buildSignupField(_suAge, 'Age',
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                          v!.isEmpty ? 'Enter age' : null),
                      _buildSignupField(_suGender, 'Gender',
                          validator: (v) =>
                          v!.isEmpty ? 'Enter gender' : null),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel',
                      style: TextStyle(color: Colors.white60)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6DA7FF)),
                  onPressed: () async {
                    if (_signupFormKey.currentState!.validate()) {
                      final created = await _registerUser(
                        context,
                        name: _suName.text.trim(),
                        username: _suUsername.text.trim(),
                        email: _suEmail.text.trim(),
                        password: _suPassword.text.trim(),
                        role: _suRole.text.trim(),
                        age: _suAge.text.trim(),
                        gender: _suGender.text.trim(),
                      );
                      if (created && mounted) Navigator.pop(context);
                    }
                  },
                  child: const Text('Sign Up',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  TextFormField _buildSignupField(
      TextEditingController ctrl,
      String label, {
        TextInputType? keyboardType,
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
      ),
      style: const TextStyle(color: Colors.white),
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  Future<bool> _registerUser(
      BuildContext context, {
        required String name,
        required String username,
        required String email,
        required String password,
        required String role,
        required String age,
        required String gender,
      }) async {
    try {
      final response = await http
          .post(
        Uri.parse(ApiConstants.addUser),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'username': username,
          'email': email,
          'password': password,
          'role': role,
          'age': age,
          'gender': gender,
        }),
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
              Text('Registration successful, you can login now.')),
        );
        return true;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Sign Up failed: ${response.body}')),
        );
        return false;
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
      return false;
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── UI ──────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F1A2B), Color(0xFF0C2438)],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.6),
                    radius: 1.2,
                    colors: [Colors.white12, Colors.transparent],
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 34),
                child: Column(
                  children: [
                    const SizedBox(height: 80),
                    GlowingIcon(isDark: true),
                    const SizedBox(height: 12),
                    const Text(
                      'SmartSeat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 40),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Username',
                        style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                    InputField(
                      controller: _usernameCtrl,
                      hint: 'Enter your username',
                      prefix: Icons.person_outline,
                      isDark: true,
                    ),
                    const SizedBox(height: 18),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Password',
                        style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                    InputField(
                      controller: _passCtrl,
                      hint: 'Enter your password',
                      prefix: Icons.lock_outline,
                      obscureText: _obscure,
                      suffix: IconButton(
                        splashRadius: 20,
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.white60,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                      isDark: true,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoggingIn
                            ? null
                            : () {
                          if (_usernameCtrl.text.trim().isEmpty ||
                              _passCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(
                                content: Text(
                                    'Please enter username and password')));
                            return;
                          }
                          loginUser(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6DA7FF),
                          disabledBackgroundColor:
                          const Color(0xFF6DA7FF).withOpacity(0.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 6,
                        ),
                        child: _isLoggingIn
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white),
                        )
                            : const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () {},
                      child: const Text('Forgot Password?',
                          style: TextStyle(color: Colors.white60)),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => showSignUpDialog(context),
                      child: const Text('Sign Up',
                          style: TextStyle(color: Colors.white60)),
                    ),
                    const SizedBox(height: 34),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}