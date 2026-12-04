




// import 'dart:math' as math;
// import 'package:flutter/material.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:smart_seat_solutions/authentication/biometric_authentication/account_picker.dart';
// import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
//
//
// import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
//
// // Replace with your paths
// import 'package:smart_seat_solutions/authentication/login_screen.dart';
// import 'package:smart_seat_solutions/components/dashboard_screen.dart';
//
// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});
//
//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }
//
// class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
//   late AnimationController _scaleController;
//   late AnimationController _fadeController;
//   late AnimationController _rotateController;
//   late AnimationController _pulseController;
//
//   late Animation<double> _scaleAnimation;
//   late Animation<double> _fadeAnimation;
//   late Animation<double> _rotateAnimation;
//   late Animation<double> _pulseAnimation;
//
//   final AuthService _authService = AuthService();
//   final MQTTService _mqttService = MQTTService();
//
//   bool _isChecking = false;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _scaleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
//     _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
//     _rotateController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));
//     _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
//       ..repeat(reverse: true);
//
//     _scaleAnimation = CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut);
//     _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
//     _rotateAnimation = CurvedAnimation(parent: _rotateController, curve: Curves.easeInOut);
//     _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
//       CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
//     );
//
//     _startAnimations();
//   }
//
//   Future<bool> _isNetworkInterfaceAvailable() async {
//     try {
//       final result = await Connectivity().checkConnectivity();
//       if (result.contains(ConnectivityResult.none)) return false;
//       if (result.contains(ConnectivityResult.wifi) || result.contains(ConnectivityResult.mobile)) {
//         return true;
//       }
//       return false;
//     } catch (e) {
//       debugPrint('Network check error: $e');
//       return false;
//     }
//   }
//
//   Future<bool> _checkMQTTConnectivity() async {
//     try {
//       debugPrint('🔌 Attempting MQTT connection...');
//       final connected = await _mqttService.initialize().timeout(
//         const Duration(seconds: 10),
//         onTimeout: () {
//           debugPrint('⏱️ MQTT connection timeout');
//           return false;
//         },
//       );
//       debugPrint('📡 MQTT Connected: $connected');
//       return connected;
//     } catch (e) {
//       debugPrint('❌ MQTT connection error: $e');
//       return false;
//     }
//   }
//
//   Future<void> _determineNextScreen() async {
//     if (_isChecking) return;
//     _isChecking = true;
//
//     debugPrint('🔍 Checking network status...');
//     final networkOn = await _isNetworkInterfaceAvailable();
//     debugPrint('📡 Network Interface: ${networkOn ? 'ON' : 'OFF'}');
//
//     if (networkOn) {
//       debugPrint('🌐 Network available → Checking MQTT connectivity...');
//       final mqttOk = await _checkMQTTConnectivity();
//       debugPrint('🔌 MQTT Connected: $mqttOk');
//
//       if (mqttOk) {
//         // Online → Go to Login
//         debugPrint('✅ Online (Network+MQTT) → Login Screen');
//         if (!mounted) return;
//         Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
//         return;
//       } else {
//         debugPrint('📴 MQTT not connected → Offline flow');
//       }
//     } else {
//       debugPrint('📴 Network offline → Offline flow');
//     }
//
//     await _handleOfflineNavigation();
//   }
//
//   Future<void> _handleOfflineNavigation() async {
//     try {
//       await _mqttService.dispose();
//     } catch (_) {}
//
//     final userIds = await _authService.getUserIds();
//     if (!mounted) return;
//
//     if (userIds.isNotEmpty) {
//       // Show account picker for offline unlock (PIN/Biometric)
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const AccountPickerScreen()),
//       );
//     } else {
//       // No local users → must login online (when possible)
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const LoginScreen()),
//       );
//     }
//   }
//
//   void _startAnimations() async {
//     await Future.delayed(const Duration(milliseconds: 300));
//     _scaleController.forward();
//     await Future.delayed(const Duration(milliseconds: 400));
//     _fadeController.forward();
//     _rotateController.forward();
//
//     await Future.delayed(const Duration(milliseconds: 2500));
//     if (mounted) {
//       await _determineNextScreen();
//     }
//   }
//
//   @override
//   void dispose() {
//     _scaleController.dispose();
//     _fadeController.dispose();
//     _rotateController.dispose();
//     _pulseController.dispose();
//     super.dispose();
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
//         child: Stack(
//           children: [
//             Positioned.fill(
//               child: DecoratedBox(
//                 decoration: BoxDecoration(
//                   gradient: RadialGradient(
//                     center: const Alignment(0, -0.3),
//                     radius: 1.5,
//                     colors: [Colors.white24, Colors.transparent],
//                   ),
//                 ),
//               ),
//             ),
//             Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   ScaleTransition(
//                     scale: _scaleAnimation,
//                     child: AnimatedBuilder(
//                       animation: _pulseAnimation,
//                       builder: (context, child) {
//                         return Transform.scale(
//                           scale: _pulseAnimation.value,
//                           child: Container(
//                             width: 120,
//                             height: 120,
//                             decoration: BoxDecoration(
//                               shape: BoxShape.circle,
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: const Color(0xFF6DA7FF).withOpacity(0.5),
//                                   blurRadius: 40,
//                                   spreadRadius: 10,
//                                 ),
//                               ],
//                               gradient: const LinearGradient(
//                                 begin: Alignment.topLeft,
//                                 end: Alignment.bottomRight,
//                                 colors: [Color(0xFF6DA7FF), Color(0xFF4A8FE7)],
//                               ),
//                             ),
//                             child: const Icon(Icons.event_seat, size: 60, color: Colors.white),
//                           ),
//                         );
//                       },
//                     ),
//                   ),
//                   const SizedBox(height: 40),
//                   FadeTransition(
//                     opacity: _fadeAnimation,
//                     child: Column(
//                       children: const [
//                         Text(
//                           'SmartSeat',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 32,
//                             fontWeight: FontWeight.bold,
//                             letterSpacing: 1.5,
//                           ),
//                         ),
//                         SizedBox(height: 8),
//                         Text(
//                           'Smart Seating Solutions',
//                           style: TextStyle(color: Colors.white70, fontSize: 14),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 60),
//                   FadeTransition(
//                     opacity: _fadeAnimation,
//                     child: AnimatedBuilder(
//                       animation: _rotateController,
//                       builder: (context, child) {
//                         return Transform.rotate(
//                           angle: _rotateAnimation.value * 2 * math.pi,
//                           child: const SizedBox(
//                             width: 40,
//                             height: 40,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 3,
//                               valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6DA7FF)),
//                             ),
//                           ),
//                         );
//                       },
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             Positioned(
//               bottom: 50,
//               left: 0,
//               right: 0,
//               child: FadeTransition(
//                 opacity: _fadeAnimation,
//                 child: const Center(
//                   child: Text(
//                     'Comfort Meets Technology',
//                     style: TextStyle(
//                       color: Colors.white38,
//                       fontSize: 12,
//                       fontWeight: FontWeight.w300,
//                       letterSpacing: 1.5,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:smart_seat_solutions/authentication/biometric_authentication/account_picker.dart';
import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
import 'package:smart_seat_solutions/authentication/login_screen.dart';
import 'package:smart_seat_solutions/components/dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _fadeController;
  late AnimationController _rotateController;
  late AnimationController _pulseController;

  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _pulseAnimation;

  final AuthService _authService = AuthService();
  final MQTTService _mqttService = MQTTService();

  bool _isChecking = false;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _rotateController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000));
    _pulseController =
    AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);

    _scaleAnimation =
        CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut);
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _rotateAnimation =
        CurvedAnimation(parent: _rotateController, curve: Curves.easeInOut);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startAnimations();
  }

  Future<bool> _isNetworkAvailable() async {
    try {
      final result = await Connectivity().checkConnectivity();
      if (result.contains(ConnectivityResult.none)) return false;
      return result.contains(ConnectivityResult.wifi) ||
          result.contains(ConnectivityResult.mobile);
    } catch (e) {
      debugPrint('[Splash] Network check error: $e');
      return false;
    }
  }

  Future<bool> _checkMQTTConnectivity() async {
    try {
      debugPrint('[Splash] Attempting MQTT connection...');
      final connected = await _mqttService.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('[Splash] MQTT timeout');
          return false;
        },
      );
      debugPrint('[Splash] MQTT connected: $connected');
      return connected;
    } catch (e) {
      debugPrint('[Splash] MQTT error: $e');
      return false;
    }
  }

  Future<void> _determineNextScreen() async {
    if (_isChecking) return;
    _isChecking = true;

    // Print debug info on every launch
    await _authService.debugDumpAll();

    debugPrint('[Splash] Checking network...');
    final networkOn = await _isNetworkAvailable();
    debugPrint('[Splash] Network: ${networkOn ? "ON" : "OFF"}');

    if (networkOn) {
      final mqttOk = await _checkMQTTConnectivity();
      if (mqttOk) {
        debugPrint('[Splash] Online → checking for existing users...');

        // Even when online: if users exist, prefer Account Picker
        // so returning users can use PIN/biometric instead of retyping credentials.
        final userIds = await _authService.getUserIds();
        if (!mounted) return;

        if (userIds.isNotEmpty) {
          debugPrint('[Splash] Online + users exist → Account Picker');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AccountPickerScreen()),
          );
        } else {
          debugPrint('[Splash] Online + no users → Login Screen');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        }
        return;
      }
    }

    // Offline path
    debugPrint('[Splash] Offline → offline navigation');
    await _handleOfflineNavigation();
  }

  Future<void> _handleOfflineNavigation() async {
    try {
      await _mqttService.dispose();
    } catch (_) {}

    final userIds = await _authService.getUserIds();
    if (!mounted) return;

    if (userIds.isNotEmpty) {
      debugPrint('[Splash] Offline + users found → Account Picker');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AccountPickerScreen()),
      );
    } else {
      debugPrint('[Splash] Offline + no users → Login Screen');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  void _startAnimations() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _scaleController.forward();
    await Future.delayed(const Duration(milliseconds: 400));
    _fadeController.forward();
    _rotateController.forward();

    await Future.delayed(const Duration(milliseconds: 2500));
    if (mounted) {
      await _determineNextScreen();
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _fadeController.dispose();
    _rotateController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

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
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.3),
                    radius: 1.5,
                    colors: [Colors.white24, Colors.transparent],
                  ),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _pulseAnimation.value,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                  const Color(0xFF6DA7FF).withOpacity(0.5),
                                  blurRadius: 40,
                                  spreadRadius: 10,
                                ),
                              ],
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF6DA7FF),
                                  Color(0xFF4A8FE7)
                                ],
                              ),
                            ),
                            child: const Icon(Icons.event_seat,
                                size: 60, color: Colors.white),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 40),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      children: const [
                        Text(
                          'SmartSeat',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Smart Seating Solutions',
                          style:
                          TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 60),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: AnimatedBuilder(
                      animation: _rotateController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotateAnimation.value * 2 * math.pi,
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(0xFF6DA7FF)),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 50,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: const Center(
                  child: Text(
                    'Comfort Meets Technology',
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

