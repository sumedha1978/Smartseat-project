// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
//
// import 'package:smart_seat_solutions/components/dashboard_screen.dart';
//
// class BiometricSetupScreen extends StatefulWidget {
//   final String userId;
//   final String username;
//
//   const BiometricSetupScreen({
//     super.key,
//     required this.userId,
//     required this.username,
//   });
//
//   @override
//   State<BiometricSetupScreen> createState() => _BiometricSetupScreenState();
// }
//
// class _BiometricSetupScreenState extends State<BiometricSetupScreen> {
//   final AuthService _authService = AuthService();
//   final _pinController = TextEditingController();
//   final _confirmPinController = TextEditingController();
//
//   bool _isLoading = false;
//   bool _biometricAvailable = false;
//   bool _enableBiometric = true; // default on if available
//   String _error = '';
//
//   @override
//   void initState() {
//     super.initState();
//     _checkBiometric();
//   }
//
//   Future<void> _checkBiromaticRationale() async {
//     // Intentionally left for future logic (e.g., strong vs weak checks).
//   }
//
//   Future<void> _checkBiometric() async {
//     final available = await _authService.canCheckBiometrics();
//     if (!mounted) return;
//     setState(() {
//       _biometricAvailable = available;
//       _enableBiometric = available; // default toggle to true if device supports it
//     });
//   }
//
//   Future<void> _setupAuthentication() async {
//     final pin = _pinController.text.trim();
//     final confirm = _confirmPinController.text.trim();
//
//     if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
//       setState(() => _error = 'PIN must be exactly 4 digits.');
//       return;
//     }
//     if (pin != confirm) {
//       setState(() => _error = 'PINs do not match.');
//       return;
//     }
//
//     setState(() {
//       _isLoading = true;
//       _error = '';
//     });
//
//     try {
//       // 1) Save PIN (PBKDF2 in AuthService)
//       await _authService.setPin(userId: widget.userId, pin: pin);
//
//       // 2) Enable biometrics for this user (optional)
//       if (_biometricAvailable && _enableBiometric) {
//         final ok = await _authService.enableBiometricForUser(widget.userId);
//         if (!ok) {
//           // Non-fatal; user can still proceed with PIN only
//           debugPrint('Biometric enable failed; continuing with PIN only.');
//         }
//       }
//
//       if (!mounted) return;
//
//       // 3) Navigate to Dashboard
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (_) => const DashboardScreen()),
//       );
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _error = 'Setup failed: ${e.toString()}';
//         _isLoading = false;
//       });
//     }
//   }
//
//   Future<void> _skipSetup() async {
//     if (!mounted) return;
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const DashboardScreen()),
//     );
//   }
//
//   @override
//   void dispose() {
//     _pinController.dispose();
//     _confirmPinController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isSmall = MediaQuery.of(context).size.height < 700;
//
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
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 30),
//             child: Column(
//               children: [
//                 Expanded(
//                   child: SingleChildScrollView(
//                     padding: const EdgeInsets.only(top: 20, bottom: 20),
//                     child: Column(
//                       children: [
//                         // Offline indicator (optional)
//                         Container(
//                           padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
//                           decoration: BoxDecoration(
//                             color: Colors.orange.withOpacity(0.25),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               const Icon(Icons.security, size: 16, color: Colors.orange),
//                               const SizedBox(width: 6),
//                               Text(
//                                 'Secure your account',
//                                 style: TextStyle(
//                                   color: Colors.orange.withOpacity(0.95),
//                                   fontSize: 12,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         const SizedBox(height: 20),
//
//                         Icon(
//                           Icons.fingerprint,
//                           size: isSmall ? 80 : 100,
//                           color: _biometricAvailable ? const Color(0xFF6DA7FF) : Colors.grey,
//                         ),
//                         const SizedBox(height: 20),
//
//                         const Text(
//                           'Setup App Security',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 24,
//                             fontWeight: FontWeight.bold,
//                           ),
//                           textAlign: TextAlign.center,
//                         ),
//                         const SizedBox(height: 8),
//
//                         Text(
//                           'Welcome, ${widget.username}\nCreate a PIN for offline access${_biometricAvailable ? ' and optionally enable biometrics' : ''}.',
//                           style: const TextStyle(color: Colors.white70, fontSize: 14),
//                           textAlign: TextAlign.center,
//                         ),
//                         const SizedBox(height: 24),
//
//                         // PIN field
//                         TextField(
//                           controller: _pinController,
//                           enabled: !_isLoading,
//                           keyboardType: TextInputType.number,
//                           maxLength: 4,
//                           obscureText: true,
//                           inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 24,
//                             letterSpacing: 10,
//                           ),
//                           textAlign: TextAlign.center,
//                           decoration: _pinDecoration('Create 4-digit PIN'),
//                         ),
//                         const SizedBox(height: 12),
//
//                         // Confirm PIN field
//                         TextField(
//                           controller: _confirmPinController,
//                           enabled: !_isLoading,
//                           keyboardType: TextInputType.number,
//                           maxLength: 4,
//                           obscureText: true,
//                           inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 24,
//                             letterSpacing: 10,
//                           ),
//                           textAlign: TextAlign.center,
//                           decoration: _pinDecoration('Confirm PIN'),
//                         ),
//
//                         if (_error.isNotEmpty)
//                           Padding(
//                             padding: const EdgeInsets.only(top: 10),
//                             child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 12)),
//                           ),
//
//                         const SizedBox(height: 16),
//
//                         if (_biometricAvailable)
//                           Container(
//                             padding: const EdgeInsets.all(14),
//                             decoration: BoxDecoration(
//                               color: Colors.white.withOpacity(0.06),
//                               borderRadius: BorderRadius.circular(10),
//                               border: Border.all(color: const Color(0xFF6DA7FF).withOpacity(0.25)),
//                             ),
//                             child: Row(
//                               children: [
//                                 const Icon(Icons.fingerprint, color: Color(0xFF6DA7FF)),
//                                 const SizedBox(width: 10),
//                                 const Expanded(
//                                   child: Text(
//                                     'Enable biometric unlock for faster access',
//                                     style: TextStyle(color: Colors.white70),
//                                   ),
//                                 ),
//                                 Switch(
//                                   value: _enableBiometric,
//                                   activeColor: const Color(0xFF6DA7FF),
//                                   onChanged: _isLoading ? null : (v) => setState(() => _enableBiometric = v),
//                                 ),
//                               ],
//                             ),
//                           ),
//
//                         const SizedBox(height: 24),
//
//                         // Setup button
//                         SizedBox(
//                           width: double.infinity,
//                           height: 50,
//                           child: ElevatedButton.icon(
//                             onPressed: _isLoading ? null : _setupAuthentication,
//                             icon: _isLoading
//                                 ? const SizedBox(
//                               width: 20,
//                               height: 20,
//                               child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
//                             )
//                                 : const Icon(Icons.lock_outline),
//                             label: Text(_biometricAvailable && _enableBiometric
//                                 ? 'Enable Biometric + PIN'
//                                 : 'Enable PIN'),
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: const Color(0xFF6DA7FF),
//                               foregroundColor: Colors.white,
//                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(height: 12),
//
//                         TextButton(
//                           onPressed: _isLoading ? null : _skipSetup,
//                           child: const Text('Skip (Less secure)', style: TextStyle(color: Colors.white70)),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//
//                 if (_isLoading)
//                   const Padding(
//                     padding: EdgeInsets.only(bottom: 20),
//                     child: CircularProgressIndicator(color: Color(0xFF6DA7FF)),
//                   ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   InputDecoration _pinDecoration(String label) {
//     return InputDecoration(
//       labelText: label,
//       labelStyle: const TextStyle(color: Colors.white70),
//       counterText: '',
//       enabledBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(10),
//         borderSide: const BorderSide(color: Colors.white38),
//       ),
//       focusedBorder: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(10),
//         borderSide: const BorderSide(color: Color(0xFF6DA7FF)),
//       ),
//       filled: true,
//       fillColor: Colors.white.withOpacity(0.1),
//     );
//   }
// }


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';
import 'package:smart_seat_solutions/components/dashboard_screen.dart';

class BiometricSetupScreen extends StatefulWidget {
  final String userId;
  final String username;

  const BiometricSetupScreen({
    super.key,
    required this.userId,
    required this.username,
  });

  @override
  State<BiometricSetupScreen> createState() => _BiometricSetupScreenState();
}

class _BiometricSetupScreenState extends State<BiometricSetupScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  final _pinFocusNode = FocusNode();
  final _confirmPinFocusNode = FocusNode();

  bool _isLoading = false;
  bool _isCheckingBiometric = true; // New: Loading state for biometric check
  bool _biometricAvailable = false;
  bool _enableBiometric = true;
  String _error = '';
  bool _showPin = false;
  bool _showConfirmPin = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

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
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _checkBiometric();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    _pinFocusNode.dispose();
    _confirmPinFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkBiometric() async {
    setState(() => _isCheckingBiometric = true);

    try {
      final available = await _authService.canCheckBiometrics();
      if (!mounted) return;

      setState(() {
        _biometricAvailable = available;
        _enableBiometric = available;
        _isCheckingBiometric = false;
      });

      _animationController.forward();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _biometricAvailable = false;
        _enableBiometric = false;
        _isCheckingBiometric = false;
      });
      _animationController.forward();
    }
  }

  Future<void> _setupAuthentication() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmPinController.text.trim();

    if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() => _error = 'PIN must be exactly 4 digits.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'PINs do not match.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      // 1) Save PIN (PBKDF2 in AuthService)
      await _authService.setPin(userId: widget.userId, pin: pin);

      // 2) Enable biometrics for this user (only if available and enabled)
      if (_biometricAvailable && _enableBiometric) {
        final ok = await _authService.enableBiometricForUser(widget.userId);
        if (!ok) {
          debugPrint('Biometric enable failed; continuing with PIN only.');
        }
      }

      if (!mounted) return;

      // Show success feedback
      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Setup failed: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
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
                    color: const Color(0xFF4CAF50).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Color(0xFF4CAF50),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Setup Complete!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _biometricAvailable && _enableBiometric
                      ? 'PIN and Biometric authentication enabled'
                      : 'PIN authentication enabled',
                  style: const TextStyle(color: Colors.white60, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DashboardScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _skipSetup() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) {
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
                    color: const Color(0xFFFF9800).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFFF9800),
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Skip Security Setup?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Without a PIN, you won\'t be able to access the app offline. You can set this up later in settings.',
                  style: TextStyle(color: Colors.white60, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: Colors.white24),
                          ),
                        ),
                        child: const Text(
                          'Go Back',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF9800),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirm == true && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    }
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
          child: _isCheckingBiometric
              ? _buildLoadingState()
              : _buildSetupContent(),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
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
              color: Color(0xFF6DA7FF),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Checking device capabilities...',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupContent() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 20, bottom: 20),
                  child: Column(
                    children: [
                      // Status Badge
                      _buildStatusBadge(),
                      const SizedBox(height: 24),

                      // Icon
                      _buildHeaderIcon(),
                      const SizedBox(height: 24),

                      // Title and Description
                      _buildHeaderText(),
                      const SizedBox(height: 32),

                      // PIN Input Section
                      _buildPinInputSection(),
                      const SizedBox(height: 16),

                      // Error Message
                      if (_error.isNotEmpty) _buildErrorMessage(),

                      const SizedBox(height: 20),

                      // Biometric Toggle (only if available)
                      if (_biometricAvailable) _buildBiometricToggle(),

                      if (_biometricAvailable) const SizedBox(height: 24),

                      // Info Card
                      _buildInfoCard(),

                      const SizedBox(height: 32),

                      // Action Buttons
                      _buildActionButtons(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _biometricAvailable
            ? const Color(0xFF4CAF50).withOpacity(0.2)
            : const Color(0xFFFF9800).withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _biometricAvailable
              ? const Color(0xFF4CAF50).withOpacity(0.3)
              : const Color(0xFFFF9800).withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _biometricAvailable ? Icons.verified_user : Icons.info_outline,
            size: 16,
            color: _biometricAvailable
                ? const Color(0xFF4CAF50)
                : const Color(0xFFFF9800),
          ),
          const SizedBox(width: 8),
          Text(
            _biometricAvailable
                ? 'Biometric Available'
                : 'PIN Only Mode',
            style: TextStyle(
              color: _biometricAvailable
                  ? const Color(0xFF4CAF50)
                  : const Color(0xFFFF9800),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderIcon() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF6DA7FF).withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Icon(
        _biometricAvailable ? Icons.fingerprint : Icons.pin,
        size: 64,
        color: const Color(0xFF6DA7FF),
      ),
    );
  }

  Widget _buildHeaderText() {
    return Column(
      children: [
        Text(
          _biometricAvailable
              ? 'Setup App Security'
              : 'Setup PIN',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'Welcome, ${widget.username}',
          style: const TextStyle(
            color: Color(0xFF6DA7FF),
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _biometricAvailable
              ? 'Create a PIN for offline access and optionally enable biometric authentication'
              : 'Create a PIN for secure offline access to your account',
          style: const TextStyle(color: Colors.white60, fontSize: 14),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildPinInputSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          // PIN Field
          _buildPinTextField(
            controller: _pinController,
            focusNode: _pinFocusNode,
            label: 'Create 4-digit PIN',
            showPin: _showPin,
            onToggleVisibility: () => setState(() => _showPin = !_showPin),
            onSubmitted: (_) => _confirmPinFocusNode.requestFocus(),
          ),
          const SizedBox(height: 16),
          // Confirm PIN Field
          _buildPinTextField(
            controller: _confirmPinController,
            focusNode: _confirmPinFocusNode,
            label: 'Confirm PIN',
            showPin: _showConfirmPin,
            onToggleVisibility: () =>
                setState(() => _showConfirmPin = !_showConfirmPin),
            onSubmitted: (_) => _setupAuthentication(),
          ),
        ],
      ),
    );
  }

  Widget _buildPinTextField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required bool showPin,
    required VoidCallback onToggleVisibility,
    required Function(String) onSubmitted,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: !_isLoading,
      keyboardType: TextInputType.number,
      maxLength: 4,
      obscureText: !showPin,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 28,
        letterSpacing: 16,
        fontWeight: FontWeight.bold,
      ),
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 14),
        counterText: '',
        suffixIcon: IconButton(
          icon: Icon(
            showPin ? Icons.visibility : Icons.visibility_off,
            color: Colors.white38,
            size: 20,
          ),
          onPressed: onToggleVisibility,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6DA7FF), width: 2),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBiometricToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF6DA7FF).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF6DA7FF).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF6DA7FF).withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.fingerprint,
              color: Color(0xFF6DA7FF),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enable Biometric',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Use fingerprint or face for faster access',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.9,
            child: Switch(
              value: _enableBiometric,
              activeColor: const Color(0xFF6DA7FF),
              activeTrackColor: const Color(0xFF6DA7FF).withOpacity(0.4),
              inactiveThumbColor: Colors.white54,
              inactiveTrackColor: Colors.white24,
              onChanged: _isLoading
                  ? null
                  : (v) => setState(() => _enableBiometric = v),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            Icons.offline_bolt,
            'Access app offline with your PIN',
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.security,
            'Your PIN is securely encrypted',
          ),
          if (_biometricAvailable) ...[
            const SizedBox(height: 12),
            _buildInfoRow(
              Icons.speed,
              'Biometric provides faster login',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white38),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _setupAuthentication,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6DA7FF),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF6DA7FF).withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _biometricAvailable && _enableBiometric
                      ? Icons.fingerprint
                      : Icons.lock_outline,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Text(
                  _biometricAvailable && _enableBiometric
                      ? 'Enable Biometric + PIN'
                      : 'Enable PIN',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _isLoading ? null : _skipSetup,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.skip_next,
                size: 18,
                color: Colors.white.withOpacity(0.5),
              ),
              const SizedBox(width: 8),
              Text(
                'Skip for now (Less secure)',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}