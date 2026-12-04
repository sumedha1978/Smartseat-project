

//
// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
// import 'package:smart_seat_solutions/authentication/login_screen.dart';
// import 'package:smart_seat_solutions/components/dashboard_screen.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// class AccountPickerScreen extends StatefulWidget {
//   const AccountPickerScreen({super.key});
//
//   @override
//   State<AccountPickerScreen> createState() => _AccountPickerScreenState();
// }
//
// class _AccountPickerScreenState extends State<AccountPickerScreen>
//     with SingleTickerProviderStateMixin {
//   final _auth = AuthService();
//   final _store = const FlutterSecureStorage();
//   List<Map<String, dynamic>> _profiles = [];
//   bool _biometricAvailable = false;
//   bool _isLoading = true;
//   late AnimationController _animationController;
//   late Animation<double> _fadeAnimation;
//
//   @override
//   void initState() {
//     super.initState();
//     _animationController = AnimationController(
//       duration: const Duration(milliseconds: 800),
//       vsync: this,
//     );
//     _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
//     );
//     _load();
//   }
//
//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _load() async {
//     final ids = await _auth.getUserIds();
//     final profiles = <Map<String, dynamic>>[];
//     for (final id in ids) {
//       final p = await _auth.getUserProfile(id);
//       if (p != null) profiles.add(p);
//     }
//     final bio = await _auth.canCheckBiometrics();
//     if (mounted) {
//       setState(() {
//         _profiles = profiles;
//         _biometricAvailable = bio;
//         _isLoading = false;
//       });
//       _animationController.forward();
//     }
//   }
//
//   void _promptAuthFor(String userId, String name) {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent,
//       isScrollControlled: true,
//       builder: (_) {
//         return Container(
//           decoration: const BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [Color(0xFF1A2A3D), Color(0xFF0F1A2B)],
//             ),
//             borderRadius: BorderRadius.only(
//               topLeft: Radius.circular(24),
//               topRight: Radius.circular(24),
//             ),
//           ),
//           child: SafeArea(
//             child: Padding(
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   // Handle bar
//                   Container(
//                     width: 40,
//                     height: 4,
//                     margin: const EdgeInsets.only(bottom: 20),
//                     decoration: BoxDecoration(
//                       color: Colors.white24,
//                       borderRadius: BorderRadius.circular(2),
//                     ),
//                   ),
//                   // Header
//                   Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: const Color(0xFF6DA7FF).withOpacity(0.2),
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: const Icon(
//                           Icons.person,
//                           color: Color(0xFF6DA7FF),
//                           size: 24,
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               name,
//                               style: const TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             const Text(
//                               'Choose authentication method',
//                               style: TextStyle(
//                                 color: Colors.white60,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 24),
//                   // PIN Login Option
//                   _buildAuthOption(
//                     icon: Icons.pin,
//                     title: 'Login with PIN',
//                     subtitle: 'Use your 4-digit PIN',
//                     color: const Color(0xFF6DA7FF),
//                     onTap: () {
//                       Navigator.pop(context);
//                       _enterPin(userId, name);
//                     },
//                   ),
//                   const SizedBox(height: 12),
//                   // Biometric Login Option
//                   if (_biometricAvailable)
//                     _buildAuthOption(
//                       icon: Icons.fingerprint,
//                       title: 'Login with Biometrics',
//                       subtitle: 'Use fingerprint or face',
//                       color: const Color(0xFF4CAF50),
//                       onTap: () async {
//                         Navigator.pop(context);
//                         final ok = await _auth.biometricLogin(userId);
//                         if (ok && mounted) {
//                           // await _store.write(
//                           //     key: 'app:last_user_id', value: userId);
//                           // Navigator.pushReplacement(
//                           //   context,
//                           //   MaterialPageRoute(
//                           //       builder: (_) => const DashboardScreen()),
//                           // );
//
//                           await _store.write(key: 'app:last_user_id', value: userId);
//
// // restore saved access token
//                           final savedToken = await _store.read(key: 'u:$userId:access_token');
//                           if (savedToken != null) {
//                             final prefs = await SharedPreferences.getInstance();
//                             await prefs.setString('accessToken', savedToken);
//                           }
//
//
// // 🔥 Add this for MQTT + BLE to get correct userId
//                           final prefs = await SharedPreferences.getInstance();
//                           await prefs.setInt('userId', int.parse(userId));
//
//                           Navigator.pushReplacement(
//                             context,
//                             MaterialPageRoute(builder: (_) => const DashboardScreen()),
//                           );
//
//                         } else {
//                           _showSnack('Biometric authentication failed');
//                         }
//                       },
//                     ),
//                   if (_biometricAvailable) const SizedBox(height: 12),
//                   // Different Account Option
//                   _buildAuthOption(
//                     icon: Icons.switch_account,
//                     title: 'Different Account',
//                     subtitle: 'Login with another account',
//                     color: const Color(0xFFFF9800),
//                     onTap: () {
//                       Navigator.pop(context);
//                       // TODO: Navigate to your LoginScreen
//                       Navigator.pushReplacement(
//                         context,
//                         MaterialPageRoute(builder: (_) => const LoginScreen()),
//                       );
//                     },
//                   ),
//                   const SizedBox(height: 16),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildAuthOption({
//     required IconData icon,
//     required String title,
//     required String subtitle,
//     required Color color,
//     required VoidCallback onTap,
//   }) {
//     return Material(
//       color: Colors.transparent,
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.circular(16),
//         child: Container(
//           padding: const EdgeInsets.all(16),
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.06),
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: color.withOpacity(0.3)),
//           ),
//           child: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: color.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Icon(icon, color: color, size: 22),
//               ),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       title,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 15,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     Text(
//                       subtitle,
//                       style: const TextStyle(
//                         color: Colors.white54,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               Icon(
//                 Icons.arrow_forward_ios,
//                 color: Colors.white38,
//                 size: 16,
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Future<void> _enterPin(String userId, String name) async {
//     final pin = await showDialog<String>(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) {
//         final c = TextEditingController();
//         return Dialog(
//           backgroundColor: Colors.transparent,
//           child: Container(
//             padding: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [Color(0xFF1A2A3D), Color(0xFF0F1A2B)],
//               ),
//               borderRadius: BorderRadius.circular(20),
//               border: Border.all(color: Colors.white10),
//             ),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF6DA7FF).withOpacity(0.2),
//                     shape: BoxShape.circle,
//                   ),
//                   child: const Icon(
//                     Icons.lock_outline,
//                     color: Color(0xFF6DA7FF),
//                     size: 32,
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 Text(
//                   'Enter PIN',
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   name,
//                   style: const TextStyle(color: Colors.white60, fontSize: 14),
//                 ),
//                 const SizedBox(height: 24),
//                 TextField(
//                   controller: c,
//                   keyboardType: TextInputType.number,
//                   maxLength: 4,
//                   obscureText: true,
//                   autofocus: true,
//                   textAlign: TextAlign.center,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 28,
//                     letterSpacing: 12,
//                     fontWeight: FontWeight.bold,
//                   ),
//                   decoration: InputDecoration(
//                     counterText: '',
//                     hintText: '• • • •',
//                     hintStyle: TextStyle(
//                       color: Colors.white24,
//                       fontSize: 28,
//                       letterSpacing: 12,
//                     ),
//                     enabledBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(12),
//                       borderSide: const BorderSide(color: Colors.white24),
//                     ),
//                     focusedBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(12),
//                       borderSide: const BorderSide(color: Color(0xFF6DA7FF)),
//                     ),
//                     filled: true,
//                     fillColor: Colors.white.withOpacity(0.06),
//                   ),
//                 ),
//                 const SizedBox(height: 24),
//                 Row(
//                   children: [
//                     Expanded(
//                       child: TextButton(
//                         onPressed: () => Navigator.pop(context),
//                         style: TextButton.styleFrom(
//                           padding: const EdgeInsets.symmetric(vertical: 14),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10),
//                             side: const BorderSide(color: Colors.white24),
//                           ),
//                         ),
//                         child: const Text(
//                           'Cancel',
//                           style: TextStyle(color: Colors.white70),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: ElevatedButton(
//                         onPressed: () => Navigator.pop(context, c.text),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: const Color(0xFF6DA7FF),
//                           padding: const EdgeInsets.symmetric(vertical: 14),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                         ),
//                         child: const Text(
//                           'Verify',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//     if (pin == null) return;
//
//     final ok = await _auth.verifyPin(userId: userId, pin: pin);
//     if (ok && mounted) {
//       // await _store.write(key: 'app:last_user_id', value: userId);
//       // Navigator.pushReplacement(
//       //     context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
//
//       await _store.write(key: 'app:last_user_id', value: userId);
//
//
//       final savedToken = await _store.read(key: 'u:$userId:access_token');
//       if (savedToken != null) {
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.setString('accessToken', savedToken);
//       }
//
//
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setInt('userId', int.parse(userId));  // ← required for MQTT/BLE
//
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const DashboardScreen()),
//       );
//     } else {
//       _showSnack('Wrong PIN or account locked. Try again later.');
//     }
//   }
//
//   void _showSnack(String msg) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg),
//         backgroundColor: const Color(0xFF1A2A3D),
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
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
//         child: SafeArea(
//           child: _isLoading
//               ? _buildLoadingState()
//               : _profiles.isEmpty
//               ? _buildEmptyState()
//               : _buildAccountList(),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildLoadingState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(20),
//             decoration: BoxDecoration(
//               color: const Color(0xFF6DA7FF).withOpacity(0.2),
//               shape: BoxShape.circle,
//             ),
//             child: const CircularProgressIndicator(
//               color: Color(0xFF6DA7FF),
//               strokeWidth: 3,
//             ),
//           ),
//           const SizedBox(height: 20),
//           const Text(
//             'Loading accounts...',
//             style: TextStyle(color: Colors.white70, fontSize: 16),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildEmptyState() {
//     return FadeTransition(
//       opacity: _fadeAnimation,
//       child: Padding(
//         padding: const EdgeInsets.all(30),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               padding: const EdgeInsets.all(30),
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.06),
//                 shape: BoxShape.circle,
//                 border: Border.all(
//                   color: const Color(0xFF6DA7FF).withOpacity(0.3),
//                 ),
//               ),
//               child: const Icon(
//                 Icons.person_add_outlined,
//                 size: 60,
//                 color: Color(0xFF6DA7FF),
//               ),
//             ),
//             const SizedBox(height: 30),
//             const Text(
//               'No Local Accounts',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 24,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(height: 12),
//             const Text(
//               'Login to add your first account and enable offline access',
//               style: TextStyle(color: Colors.white60, fontSize: 14),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 40),
//             SizedBox(
//               width: double.infinity,
//               height: 54,
//               child: ElevatedButton.icon(
//                 onPressed: () {
//                   // TODO: Navigate to LoginScreen for first-time registration
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (_) => const LoginScreen()),
//                   );
//                 },
//                 icon: const Icon(Icons.login),
//                 label: const Text(
//                   'Login to Add Account',
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//                 ),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: const Color(0xFF6DA7FF),
//                   foregroundColor: Colors.white,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   elevation: 0,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildAccountList() {
//     return FadeTransition(
//       opacity: _fadeAnimation,
//       child: Column(
//         children: [
//           // Custom App Bar
//           Padding(
//             padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(10),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF6DA7FF).withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: const Icon(
//                     Icons.account_circle,
//                     color: Color(0xFF6DA7FF),
//                     size: 24,
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 const Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         'Choose Account',
//                         style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 20,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       Text(
//                         'Select an account to continue',
//                         style: TextStyle(color: Colors.white60, fontSize: 12),
//                       ),
//                     ],
//                   ),
//                 ),
//                 // Biometric indicator
//                 if (_biometricAvailable)
//                   Container(
//                     padding: const EdgeInsets.all(8),
//                     decoration: BoxDecoration(
//                       color: const Color(0xFF4CAF50).withOpacity(0.2),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: const Icon(
//                       Icons.fingerprint,
//                       color: Color(0xFF4CAF50),
//                       size: 20,
//                     ),
//                   ),
//               ],
//             ),
//           ),
//           const SizedBox(height: 10),
//           // Account List
//           Expanded(
//             child: ListView.builder(
//               padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//               itemCount: _profiles.length,
//               itemBuilder: (_, i) {
//                 final p = _profiles[i];
//                 return _buildAccountCard(p, i);
//               },
//             ),
//           ),
//           // Add Another Account Button
//           Padding(
//             padding: const EdgeInsets.all(20),
//             child: SizedBox(
//               width: double.infinity,
//               height: 50,
//               child: OutlinedButton.icon(
//                 onPressed: () {
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (_) => const LoginScreen()),
//                   );
//                 },
//                 icon: const Icon(Icons.add, size: 20),
//                 label: const Text('Add Another Account'),
//                 style: OutlinedButton.styleFrom(
//                   foregroundColor: const Color(0xFF6DA7FF),
//                   side: const BorderSide(color: Color(0xFF6DA7FF)),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildAccountCard(Map<String, dynamic> profile, int index) {
//     final colors = [
//       const Color(0xFF6DA7FF),
//       const Color(0xFF4CAF50),
//       const Color(0xFFFF9800),
//       const Color(0xFFE91E63),
//       const Color(0xFF9C27B0),
//     ];
//     final color = colors[index % colors.length];
//
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: () => _promptAuthFor(
//             profile['userId'],
//             profile['displayName'] ?? profile['username'],
//           ),
//           borderRadius: BorderRadius.circular(16),
//           child: Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.white.withOpacity(0.06),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: Colors.white10),
//             ),
//             child: Row(
//               children: [
//                 // Avatar
//                 Container(
//                   width: 56,
//                   height: 56,
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [color, color.withOpacity(0.7)],
//                     ),
//                     borderRadius: BorderRadius.circular(14),
//                   ),
//                   child: Center(
//                     child: Text(
//                       (profile['displayName'] ?? profile['username'] ?? 'U')
//                           .toString()
//                           .substring(0, 1)
//                           .toUpperCase(),
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 24,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 14),
//                 // User Info
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         profile['displayName'] ?? profile['username'] ?? 'User',
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 16,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                       const SizedBox(height: 2),
//                       Text(
//                         profile['username'] ?? '',
//                         style: const TextStyle(
//                           color: Colors.white54,
//                           fontSize: 13,
//                         ),
//                       ),
//                       const SizedBox(height: 6),
//                       // Security indicators
//                       Row(
//                         children: [
//                           _buildSecurityBadge(
//                             Icons.pin,
//                             'PIN',
//                             const Color(0xFF6DA7FF),
//                           ),
//                           if (_biometricAvailable) ...[
//                             const SizedBox(width: 8),
//                             _buildSecurityBadge(
//                               Icons.fingerprint,
//                               'Bio',
//                               const Color(0xFF4CAF50),
//                             ),
//                           ],
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//                 // Arrow
//                 Container(
//                   padding: const EdgeInsets.all(8),
//                   decoration: BoxDecoration(
//                     color: Colors.white.withOpacity(0.06),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: const Icon(
//                     Icons.arrow_forward_ios,
//                     color: Colors.white38,
//                     size: 16,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSecurityBadge(IconData icon, String label, Color color) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.15),
//         borderRadius: BorderRadius.circular(6),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, size: 12, color: color),
//           const SizedBox(width: 4),
//           Text(
//             label,
//             style: TextStyle(
//               color: color,
//               fontSize: 10,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
import 'package:smart_seat_solutions/authentication/login_screen.dart';
import 'package:smart_seat_solutions/components/dashboard_screen.dart';
import 'package:smart_seat_solutions/services/offline_queue_service.dart';

class AccountPickerScreen extends StatefulWidget {
  const AccountPickerScreen({super.key});

  @override
  State<AccountPickerScreen> createState() => _AccountPickerScreenState();
}

class _AccountPickerScreenState extends State<AccountPickerScreen>
    with SingleTickerProviderStateMixin {
  final _auth = AuthService();
  final _store = const FlutterSecureStorage();
  final _offlineQueue = OfflineQueueService();

  List<Map<String, dynamic>> _profiles = [];
  bool _biometricAvailable = false;
  bool _isLoading = true;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _load();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Debug dump on every load
    await _auth.debugDumpAll();

    final ids = await _auth.getUserIds();
    final profiles = <Map<String, dynamic>>[];

    for (final id in ids) {
      final p = await _auth.getUserProfile(id);
      if (p != null) {
        // Enrich with PIN + biometric info for debugging
        final hasPin = await _auth.isPinConfigured(id);
        final hasBio = await _auth.isBiometricEnabled(id);
        final queueLen = (await _offlineQueue.getBleQueue(id)).length;
        debugPrint('[AccountPicker] user=$id hasPin=$hasPin '
            'biometric=$hasBio bleQueue=$queueLen');
        profiles.add(p);
      }
    }

    final bio = await _auth.canCheckBiometrics();
    if (mounted) {
      setState(() {
        _profiles = profiles;
        _biometricAvailable = bio;
        _isLoading = false;
      });
      _animationController.forward();
    }
  }

  // ── Session restore after offline auth ──────────────────────────────────────

  Future<void> _restoreSession(String userId) async {
    // Persist last_user_id for services that need it
    await _store.write(key: 'app:last_user_id', value: userId);

    // Restore saved access token to SharedPreferences
    final savedToken = await _store.read(key: 'u:$userId:access_token');
    final prefs = await SharedPreferences.getInstance();
    if (savedToken != null) {
      await prefs.setString('accessToken', savedToken);
    }

    // Restore userId int (required for MQTT/BLE services)
    await prefs.setInt('userId', int.parse(userId));

    debugPrint('[AccountPicker] Session restored for user=$userId '
        '(token: ${savedToken != null ? "present" : "absent"})');
  }

  // ── Auth prompt bottom sheet ─────────────────────────────────────────────────

  void _promptAuthFor(String userId, String name) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,

      builder: (_) => _AuthBottomSheet(
        userId: userId,
        name: name,
        biometricAvailable: _biometricAvailable,
        onPinSelected: () {
          Navigator.pop(context);
          _enterPin(userId, name);
        },
        onBiometricSelected: () async {
          Navigator.pop(context);
          final ok = await _auth.biometricLogin(userId);
          if (ok && mounted) {
            await _restoreSession(userId);
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
            );
          } else {
            _showSnack('Biometric authentication failed');
          }
        },
        onDifferentAccount: () {
          Navigator.pop(context);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        },
      ),
    );
  }

  // ── PIN dialog ───────────────────────────────────────────────────────────────

  Future<void> _enterPin(String userId, String name) async {
    final pin = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PinDialog(name: name),
    );
    if (pin == null) return;

    final ok = await _auth.verifyPin(userId: userId, pin: pin);
    if (ok && mounted) {
      await _restoreSession(userId);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    } else {
      final remaining = await _auth.pinLockoutRemainingSeconds(userId);
      if (remaining > 0) {
        _showSnack('PIN locked. Try again in ${remaining}s.');
      } else {
        _showSnack('Wrong PIN. Try again.');
      }
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        // content: Text(msg,style: TextStyle(color: Colors.white),),
        content: Text(msg),
        // backgroundColor: const Color(0xFF1A2A3D),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: SafeArea(
          child: _isLoading
              ? _buildLoading()
              : _profiles.isEmpty
              ? _buildEmpty()
              : _buildList(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF6DA7FF).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
                color: Color(0xFF6DA7FF), strokeWidth: 3),
          ),
          const SizedBox(height: 20),
          const Text('Loading accounts...',
              style: TextStyle(color: Colors.white70, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFF6DA7FF).withOpacity(0.3)),
              ),
              child: const Icon(Icons.person_add_outlined,
                  size: 60, color: Color(0xFF6DA7FF)),
            ),
            const SizedBox(height: 30),
            const Text('No Local Accounts',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text(
              'Login to add your first account and enable offline access',
              style: TextStyle(color: Colors.white60, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen())),
                icon: const Icon(Icons.login),
                label: const Text('Login to Add Account',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6DA7FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6DA7FF).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.account_circle,
                      color: Color(0xFF6DA7FF), size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Choose Account',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      Text('Select an account to continue',
                          style: TextStyle(
                              color: Colors.white60, fontSize: 12)),
                    ],
                  ),
                ),
                if (_biometricAvailable)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.fingerprint,
                        color: Color(0xFF4CAF50), size: 20),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              itemCount: _profiles.length,
              itemBuilder: (_, i) => _AccountCard(
                profile: _profiles[i],
                index: i,
                biometricAvailable: _biometricAvailable,
                onTap: () => _promptAuthFor(
                  _profiles[i]['userId'],
                  _profiles[i]['displayName'] ??
                      _profiles[i]['username'] ??
                      'User',
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen())),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Add Another Account'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6DA7FF),
                  side: const BorderSide(color: Color(0xFF6DA7FF)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Account card ──────────────────────────────────────────────────────────────

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.profile,
    required this.index,
    required this.biometricAvailable,
    required this.onTap,
  });

  final Map<String, dynamic> profile;
  final int index;
  final bool biometricAvailable;
  final VoidCallback onTap;

  static const _colors = [
    Color(0xFF6DA7FF),
    Color(0xFF4CAF50),
    Color(0xFFFF9800),
    Color(0xFFE91E63),
    Color(0xFF9C27B0),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[index % _colors.length];
    final initials = (profile['displayName'] ?? profile['username'] ?? 'U')
        .toString()
        .substring(0, 1)
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [color, color.withOpacity(0.7)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(initials,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile['displayName'] ??
                            profile['username'] ??
                            'User',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile['username'] ?? '',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _Badge(Icons.pin, 'PIN', const Color(0xFF6DA7FF)),
                          if (biometricAvailable) ...[
                            const SizedBox(width: 8),
                            _Badge(Icons.fingerprint, 'Bio',
                                const Color(0xFF4CAF50)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.arrow_forward_ios,
                      color: Colors.white38, size: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.label, this.color);
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ── Auth method bottom sheet ──────────────────────────────────────────────────

class _AuthBottomSheet extends StatelessWidget {
  const _AuthBottomSheet({
    required this.userId,
    required this.name,
    required this.biometricAvailable,
    required this.onPinSelected,
    required this.onBiometricSelected,
    required this.onDifferentAccount,
  });

  final String userId;
  final String name;
  final bool biometricAvailable;
  final VoidCallback onPinSelected;
  final VoidCallback onBiometricSelected;
  final VoidCallback onDifferentAccount;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A2A3D), Color(0xFF0F1A2B)],
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6DA7FF).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.person,
                        color: Color(0xFF6DA7FF), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        const Text('Choose authentication method',
                            style: TextStyle(
                                color: Colors.white60, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _AuthOption(
                icon: Icons.pin,
                title: 'Login with PIN',
                subtitle: 'Use your 4-digit PIN',
                color: const Color(0xFF6DA7FF),
                onTap: onPinSelected,
              ),
              if (biometricAvailable) ...[
                const SizedBox(height: 12),
                _AuthOption(
                  icon: Icons.fingerprint,
                  title: 'Login with Biometrics',
                  subtitle: 'Use fingerprint or face',
                  color: const Color(0xFF4CAF50),
                  onTap: onBiometricSelected,
                ),
              ],
              const SizedBox(height: 12),
              _AuthOption(
                icon: Icons.switch_account,
                title: 'Different Account',
                subtitle: 'Login with another account',
                color: const Color(0xFFFF9800),
                onTap: onDifferentAccount,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthOption extends StatelessWidget {
  const _AuthOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios,
                  color: Colors.white38, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── PIN dialog ───────────────────────────────────────────────────────────────

class _PinDialog extends StatelessWidget {
  const _PinDialog({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final c = TextEditingController();
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A2A3D), Color(0xFF0F1A2B)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF6DA7FF).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline,
                  color: Color(0xFF6DA7FF), size: 32),
            ),
            const SizedBox(height: 16),
            const Text('Enter PIN',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(name,
                style:
                const TextStyle(color: Colors.white60, fontSize: 14)),
            const SizedBox(height: 24),
            TextField(
              controller: c,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  letterSpacing: 12,
                  fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                counterText: '',
                hintText: '• • • •',
                hintStyle: TextStyle(
                    color: Colors.white24,
                    fontSize: 28,
                    letterSpacing: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  const BorderSide(color: Color(0xFF6DA7FF)),
                ),
                filled: true,
                fillColor: Colors.white.withOpacity(0.06),
              ),
              onSubmitted: (val) {
                if (val.length == 4) Navigator.pop(context, val);
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding:
                      const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Colors.white24),
                      ),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(color: Colors.white70)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, c.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6DA7FF),
                      padding:
                      const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Verify',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}