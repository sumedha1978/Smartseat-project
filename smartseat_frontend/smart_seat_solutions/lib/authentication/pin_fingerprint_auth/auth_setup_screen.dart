
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_seat_solutions/authentication/pin_fingerprint_auth/auth_service.dart';
import 'package:smart_seat_solutions/components/dashboard_screen.dart';



class AuthSetupScreen extends StatefulWidget {
  const AuthSetupScreen({super.key});

  @override
  State<AuthSetupScreen> createState() => _AuthSetupScreenState();
}

class _AuthSetupScreenState extends State<AuthSetupScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _biometricAvailable = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final available = await _authService.canCheckBiometrics();
    if (mounted) {
      setState(() => _biometricAvailable = available);
    }
  }
  //
  // Future<void> _enablePINOnly() async {
  //   Navigator.push(
  //     context,
  //     MaterialPageRoute(
  //       builder: (context) => PinEntryScreen(
  //         isSetup: true,
  //         onPinSet: (success) {
  //           if (success) {
  //             Navigator.pushReplacement(
  //               context,
  //               MaterialPageRoute(builder: (context) => const DashboardScreen()),
  //             );
  //           }
  //         },
  //       ),
  //     ),
  //   );
  // }

  Future<void> _enableBiometricAndPIN() async {
    // Test fingerprint first, fallback to PIN
    final success = await _authService.authenticateWithBiometrics(
      reason: 'Set up fingerprint authentication',
    );

    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    }
    // else {
    //   // Fallback to PIN setup
    //   Navigator.push(
    //     context,
    //     MaterialPageRoute(
    //       builder: (context) => PinEntryScreen(
    //         isSetup: true,
    //         onPinSet: (success) {
    //           if (success) {
    //             Navigator.pushReplacement(
    //               context,
    //               MaterialPageRoute(builder: (context) => const DashboardScreen()),
    //             );
    //           }
    //         },
    //       ),
    //     ),
    //   );
    // }
  }


  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F1A2B), Color(0xFF0C2438)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Icon(
                          Icons.security,
                          size: isSmallScreen ? 80 : 120,
                          color: const Color(0xFF6DA7FF),
                        ),
                        const SizedBox(height: 30),
                        const Text(
                          'Secure Your App',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Choose your preferred authentication method',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // PIN Option
                        // _buildAuthOption(
                        //   icon: Icons.lock_outline,
                        //   title: 'PIN (4 digits)',
                        //   subtitle: 'Quick & reliable for offline use',
                        //   color: Colors.orange,
                        //   onTap: _enablePINOnly,
                        // ),
                        const SizedBox(height: 20),

                        // Biometric + PIN Option
                        if (_biometricAvailable)
                          _buildAuthOption(
                            icon: Icons.fingerprint,
                            title: 'Fingerprint + PIN',
                            subtitle: 'Fastest & most secure (Recommended)',
                            color: const Color(0xFF6DA7FF),
                            onTap: _enableBiometricAndPIN,  // ✅ FIXED
                          ),

                        // Biometric Unavailable
                        if (!_biometricAvailable)
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.fingerprint_outlined, color: Colors.grey),
                                SizedBox(width: 10),
                                Text(
                                  'Fingerprint not available',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 40),
                        TextButton(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const DashboardScreen(),
                            ),
                          ),
                          child: const Text(
                            'Skip for now (Less secure)',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
