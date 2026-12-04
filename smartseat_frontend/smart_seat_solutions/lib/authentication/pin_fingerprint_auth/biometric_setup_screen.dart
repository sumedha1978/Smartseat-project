
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_seat_solutions/authentication/pin_fingerprint_auth/auth_service.dart';
import 'package:smart_seat_solutions/components/dashboard_screen.dart';


class BiometricSetupScreen extends StatefulWidget {
  const BiometricSetupScreen({super.key});

  @override
  State<BiometricSetupScreen> createState() => _BiometricSetupScreenState();
}

class _BiometricSetupScreenState extends State<BiometricSetupScreen> {
  final AuthService _authService = AuthService();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  bool _isLoading = false;
  bool _biometricAvailable = false;
  String _error = '';
  String? _storedUsername;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
    _loadUsername();
  }

  Future<void> _checkBiometric() async {
    bool available = await _authService.canCheckBiometrics();
    if (mounted) {
      setState(() => _biometricAvailable = available);
    }
  }

  Future<void> _loadUsername() async {
    _storedUsername = await _authService.getStoredUsername();
    if (mounted) setState(() {});
  }

  Future<void> _setupAuthentication() async {
    if (_pinController.text.length != 4) {
      setState(() => _error = 'PIN must be 4 digits');
      return;
    }

    if (_pinController.text != _confirmPinController.text) {
      setState(() => _error = 'PINs do not match');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      await _authService.setPin(_pinController.text);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Setup failed: ${e.toString()}';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _skipSetup() async {
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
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
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                // ✅ FIXED: Use Expanded + SingleChildScrollView
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 20, bottom: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Offline Indicator
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wifi_off,
                                  size: 16, color: Colors.orange),
                              const SizedBox(width: 5),
                              Text(
                                'Offline Mode - Setup Required',
                                style: TextStyle(
                                    color: Colors.orange.withOpacity(0.9),
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Icon - Responsive size
                        Icon(
                          Icons.fingerprint,
                          size: MediaQuery.of(context).size.height < 700 ? 80 : 100,
                          color: _biometricAvailable
                              ? const Color(0xFF6DA7FF)
                              : Colors.grey,
                        ),
                        const SizedBox(height: 20),

                        const Text(
                          'Setup App Security',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),

                        Text(
                          _storedUsername != null
                              ? 'Welcome back, $_storedUsername!\nEnable PIN for offline access'
                              : 'Enable PIN/Biometric for offline access',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),

                        // PIN Input
                        TextField(
                          controller: _pinController,
                          enabled: !_isLoading,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          obscureText: true,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              letterSpacing: 10
                          ),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: 'Create 4-Digit PIN',
                            labelStyle: const TextStyle(color: Colors.white70),
                            counterText: '',
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Colors.white38),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF6DA7FF)),
                            ),
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.1),
                          ),
                        ),
                        const SizedBox(height: 15),

                        // Confirm PIN Input
                        TextField(
                          controller: _confirmPinController,
                          enabled: !_isLoading,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          obscureText: true,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              letterSpacing: 10
                          ),
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            labelText: 'Confirm PIN',
                            labelStyle: const TextStyle(color: Colors.white70),
                            counterText: '',
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Colors.white38),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF6DA7FF)),
                            ),
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.1),
                          ),
                        ),

                        // Error Message
                        if (_error.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              _error,
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 12
                              ),
                            ),
                          ),

                        const SizedBox(height: 30),

                        // Setup Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _setupAuthentication,
                            icon: _isLoading
                                ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white
                                )
                            )
                                : const Icon(Icons.lock_outline),
                            label: Text(_biometricAvailable
                                ? 'Enable Biometric + PIN'
                                : 'Enable PIN Only'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6DA7FF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),

                        // Skip Button
                        TextButton(
                          onPressed: _isLoading ? null : _skipSetup,
                          child: const Text(
                            'Skip (Limited offline access)',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Loading Indicator at Bottom
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 20),
                    child: CircularProgressIndicator(color: Color(0xFF6DA7FF)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
