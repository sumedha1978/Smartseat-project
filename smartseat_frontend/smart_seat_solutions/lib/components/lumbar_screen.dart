//
//
//
//
//
//
//
//
//
//
// import 'dart:async';
// import 'dart:convert';
// import 'dart:math';
//
// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
// import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
//
// // Toggle type enum for different animations
// enum _ToggleType {
//   compressor,
//   valve
// }
//
// class LumbarScreen extends StatefulWidget {
//   final bool isDark;
//   final int initialPressure;
//   final bool mqttConnected;
//   final MQTTService mqttService;
//
//   final bool lumbarCompressorActive;
//   final bool valve1Active;
//   final bool valve2Active;
//
//   /// Callbacks to inform Dashboard about toggle state changes
//   final Function(bool) onLumbarCompressorToggle;
//   final Function(bool) onValve1Toggle;
//   final Function(bool) onValve2Toggle;
//   final BLEService bluetoothService;
//
//   // Lumbar level notifier (0–5) from Dashboard
//   final ValueNotifier<int> lumbarLevelNotifier;
//
//   const LumbarScreen({
//     Key? key,
//     required this.isDark,
//     this.initialPressure = 30,
//     required this.mqttConnected,
//     required this.mqttService,
//     required this.lumbarCompressorActive,
//     required this.valve1Active,
//     required this.valve2Active,
//     required this.onLumbarCompressorToggle,
//     required this.onValve1Toggle,
//     required this.onValve2Toggle,
//     required this.lumbarLevelNotifier,
//     required this.bluetoothService
//   }) : super(key: key);
//
//   @override
//   State<LumbarScreen> createState() => _LumbarScreenState();
// }
//
// class _LumbarScreenState extends State<LumbarScreen>
//     with SingleTickerProviderStateMixin {
//   late int pressure;
//   late bool lumbarActive;
//   late bool valve1Active;
//   late bool valve2Active;
//
//   // Valve levels kept local as before
//   double valve1Level = 0;
//   double valve2Level = 0;
//
//   // Local cache of lumbar level (0–5), but source of truth is ValueNotifier
//   int lumbarLevel = 0;
//
//   late AnimationController _controller;
//   late Animation<double> _animation;
//
//   // Flag to prevent duplicate publishing
//   bool _isInternalUpdate = false;
//
//   @override
//   void initState() {
//     super.initState();
//     pressure = widget.initialPressure;
//     lumbarActive = widget.lumbarCompressorActive;
//     valve1Active = widget.valve1Active;
//     valve2Active = widget.valve2Active;
//
//     // Initialize level from notifier
//     lumbarLevel = widget.lumbarLevelNotifier.value.clamp(0, 5);
//
//     // Listen to changes from voice assistant or other sources
//     widget.lumbarLevelNotifier.addListener(_onLumbarLevelChanged);
//
//     widget.mqttService.lumbarCompressorNotifier
//         .addListener(_onLumbarFeedback);
//     widget.mqttService.lumbarValve2Notifier.addListener(_onValve1Feedback);
//     widget.mqttService.lumbarValve3Notifier.addListener(_onValve2Feedback);
//
//     _controller = AnimationController(
//       duration: const Duration(milliseconds: 500),
//       vsync: this,
//     );
//     _animation = Tween<double>(
//       begin: _pressureLevel(pressure),
//       end: _pressureLevel(pressure),
//     ).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
//     );
//   }
//
//   void _onLumbarLevelChanged() {
//     if (!mounted) return;
//     setState(() {
//       lumbarLevel = widget.lumbarLevelNotifier.value.clamp(0, 5);
//     });
//   }
//
//   void _onLumbarFeedback() {
//     final feedbackVal = widget.mqttService.lumbarCompressorNotifier.value;
//
//     if (!mounted) return;
//
//     if (!feedbackVal) {
//       setState(() {
//         lumbarActive = false;
//       });
//       widget.onLumbarCompressorToggle(false);
//     }
//   }
//
//   void _onValve1Feedback() {
//     final feedbackVal = widget.mqttService.lumbarValve2Notifier.value;
//
//     if (!mounted) return;
//
//     if (!feedbackVal) {
//       setState(() {
//         valve1Active = false;
//       });
//       widget.onValve1Toggle(false);
//     }
//   }
//
//   void _onValve2Feedback() {
//     final feedbackVal = widget.mqttService.lumbarValve3Notifier.value;
//
//     if (!mounted) return;
//
//     if (!feedbackVal) {
//       setState(() {
//         valve2Active = false;
//       });
//       widget.onValve2Toggle(false);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant LumbarScreen oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     // Only publish if this is NOT an internal update (i.e., it's from personalization load)
//     // Internal updates are triggered by manual toggle or voice commands
//     if (widget.lumbarCompressorActive != oldWidget.lumbarCompressorActive) {
//       setState(() {
//         lumbarActive = widget.lumbarCompressorActive;
//       });
//       if (!_isInternalUpdate) {
//         _publishLumbarCompressor(lumbarActive);
//       }
//     }
//
//     if (widget.valve1Active != oldWidget.valve1Active) {
//       setState(() {
//         valve1Active = widget.valve1Active;
//       });
//       if (!_isInternalUpdate) {
//         _publishValve1(valve1Active);
//       }
//     }
//
//     if (widget.valve2Active != oldWidget.valve2Active) {
//       setState(() {
//         valve2Active = widget.valve2Active;
//       });
//       if (!_isInternalUpdate) {
//         _publishValve2(valve2Active);
//       }
//     }
//
//     // Reset the flag after processing
//     _isInternalUpdate = false;
//   }
//
//   double _pressureLevel(int value) => (value.clamp(0, 100)) / 100;
//
//   Future<int?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     final int? userId = prefs.getInt('userId') ?? 0;
//     return userId;
//   }
//
//   Future<void> _publishLumbarCompressor(bool val) async {
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService
//           .publishMessage('seat/lumbar/compressor2', message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/lumbar/compressor2",
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   Future<void> _publishValve1(bool val) async {
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService.publishMessage('seat/lumbar/valve2', message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/lumbar/valve2",
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   Future<void> _publishValve2(bool val) async {
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService.publishMessage('seat/lumbar/valve3', message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/lumbar/valve3",
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   // Publish lumbar level (0–5) on adjustment topic
//   Future<void> _publishLumbarAdjustment(int level) async {
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": level,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService.publishMessage(
//         'seat/lumbar/compressor2/adjustment',
//         message,
//       );
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/lumbar/compressor2/adjustment",
//         "value": level,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   void _updateLumbar(bool value) {
//     _isInternalUpdate = true; // Set flag before callback
//     setState(() {
//       lumbarActive = value;
//       if (lumbarActive) {
//         valve1Active = false;
//         valve2Active = false;
//         // Publish OFF signals for both valves
//         _publishValve1(false);
//         _publishValve2(false);
//       }
//     });
//     widget.onLumbarCompressorToggle(value);
//     _publishLumbarCompressor(value);
//   }
//
//   void _updateValve1(bool value) {
//     _isInternalUpdate = true; // Set flag before callback
//     setState(() {
//       valve1Active = value;
//     });
//     widget.onValve1Toggle(value);
//     _publishValve1(value);
//   }
//
//   void _updateValve2(bool value) {
//     _isInternalUpdate = true; // Set flag before callback
//     setState(() {
//       valve2Active = value;
//     });
//     widget.onValve2Toggle(value);
//     _publishValve2(value);
//   }
//
//   // Update lumbar level from slider (0–5)
//   void _updateLumbarLevel(double value) {
//     final intLevel = value.round().clamp(0, 5);
//     // Update notifier so Dashboard and voice assistant stay in sync
//     widget.lumbarLevelNotifier.value = intLevel;
//     setState(() {
//       lumbarLevel = intLevel;
//     });
//     // Publish adjustment MQTT
//     _publishLumbarAdjustment(intLevel);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = widget.isDark;
//     final textColor = isDark ? Colors.white : Colors.black87;
//     final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//
//     String connectionLabel;
//     Color connectionColor;
//
//     if (widget.mqttConnected) {
//       connectionLabel = "MQTT Connected";
//       connectionColor = isDark ? Colors.greenAccent : Colors.green.shade900;
//     } else if (widget.bluetoothService.connectionState ==
//         BluetoothConnectionState.connected) {
//       connectionLabel = "BLE Connected";
//       connectionColor = isDark ? Colors.blueAccent : Colors.blue.shade900;
//     } else {
//       connectionLabel = "Offline Mode";
//       connectionColor = isDark ? Colors.orangeAccent : Colors.orange.shade900;
//     }
//
//     return Theme(
//       data: isDark ? ThemeData.dark() : ThemeData.light(),
//       child: Scaffold(
//         body: Container(
//           width: double.infinity,
//           height: double.infinity,
//           decoration: BoxDecoration(
//             gradient: isDark
//                 ? const LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [Color(0xFF0F1A2B), Color(0xFF0C2438)],
//             )
//                 : const LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [Colors.white, Colors.blueAccent],
//             ),
//           ),
//           child: SingleChildScrollView(
//             child: Padding(
//               padding:
//               const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Header with connection status
//                   Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "Lumbar Support",
//                               style: TextStyle(
//                                 color: textColor,
//                                 fontSize: 20,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             Text(
//                               "SmartSeat - Always ready",
//                               style: TextStyle(
//                                 color: textColor.withOpacity(0.8),
//                                 fontSize: 13,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       Container(
//                         decoration: BoxDecoration(
//                           color: connectionColor,
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 10, vertical: 5),
//                         child: Row(
//                           children: [
//                             Icon(
//                               widget.mqttConnected
//                                   ? Icons.wifi
//                                   : (widget.bluetoothService.connectionState ==
//                                   BluetoothConnectionState.connected
//                                   ? Icons.bluetooth_connected
//                                   : Icons.phonelink_off),
//                               color: Colors.white,
//                               size: 15,
//                             ),
//                             const SizedBox(width: 5),
//                             Text(
//                               connectionLabel,
//                               style: const TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ],
//                         ),
//                       )
//                     ],
//                   ),
//                   const SizedBox(height: 18),
//
//                   // Section Label
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Compression System',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//
//                   // Lumbar Compressor toggle card with animation
//                   _ToggleIconCard(
//                     label: 'Lumbar Compressor',
//                     status: lumbarActive ? 'Active' : 'Inactive',
//                     icon: Icons.chair_alt_outlined,
//                     isEnabled: lumbarActive,
//                     isDark: isDark,
//                     type: _ToggleType.compressor,
//                     onChanged: _updateLumbar,
//                   ),
//                   const SizedBox(height: 18),
//
//                   // Current Level Display Card
//                   _AnimatedLevelDisplayCard(
//                     isDark: isDark,
//                     lumbarLevel: lumbarLevel,
//                     lumbarActive: lumbarActive,
//                   ),
//                   const SizedBox(height: 12),
//
//                   // Lumbar level slider (0–5) with animated container and level indicators
//                   _AnimatedSliderCard(
//                     isDark: isDark,
//                     lumbarLevel: lumbarLevel,
//                     lumbarActive: lumbarActive,
//                     onChanged: _updateLumbarLevel,
//                   ),
//                   const SizedBox(height: 24),
//
//                   // Section Label for Valves
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Valve Control',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//
//                   // Valve 1 toggle card with animation
//                   _ToggleIconCard(
//                     label: 'Valve 1',
//                     status: valve1Active ? 'Open' : 'Closed',
//                     icon: Icons.toggle_on_outlined,
//                     isEnabled: valve1Active,
//                     isDark: isDark,
//                     type: _ToggleType.valve,
//                     onChanged: !lumbarActive ? _updateValve1 : null,
//                     isDisabled: lumbarActive,
//                   ),
//                   const SizedBox(height: 12),
//
//                   // Valve 2 toggle card with animation
//                   _ToggleIconCard(
//                     label: 'Valve 2',
//                     status: valve2Active ? 'Open' : 'Closed',
//                     icon: Icons.toggle_off_outlined,
//                     isEnabled: valve2Active,
//                     isDark: isDark,
//                     type: _ToggleType.valve,
//                     onChanged: !lumbarActive ? _updateValve2 : null,
//                     isDisabled: lumbarActive,
//                   ),
//                   const SizedBox(height: 22),
//
//                   // Offline mode banner
//                   if (!widget.mqttConnected &&
//                       widget.bluetoothService.connectionState !=
//                           BluetoothConnectionState.connected)
//                     AnimatedContainer(
//                       duration: const Duration(milliseconds: 300),
//                       curve: Curves.easeInOut,
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: isDark
//                             ? Colors.orange.shade900.withOpacity(0.3)
//                             : Colors.orange.shade100,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(
//                           color: isDark
//                               ? Colors.orangeAccent.withOpacity(0.5)
//                               : Colors.orange.shade300,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(Icons.info_outline,
//                               color: Colors.orange.shade700, size: 20),
//                           const SizedBox(width: 10),
//                           Expanded(
//                             child: Text(
//                               'Offline mode: Controls available but not connected. Commands will be queued.',
//                               style: TextStyle(
//                                 color: isDark
//                                     ? Colors.orange.shade200
//                                     : Colors.orange.shade900,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     widget.lumbarLevelNotifier.removeListener(_onLumbarLevelChanged);
//     widget.mqttService.lumbarCompressorNotifier
//         .removeListener(_onLumbarFeedback);
//     widget.mqttService.lumbarValve2Notifier.removeListener(_onValve1Feedback);
//     widget.mqttService.lumbarValve3Notifier.removeListener(_onValve2Feedback);
//     super.dispose();
//   }
// }
//
// // ============================================================================
// // ANIMATED LEVEL DISPLAY CARD (Shows current level like Suspension)
// // ============================================================================
// class _AnimatedLevelDisplayCard extends StatefulWidget {
//   final bool isDark;
//   final int lumbarLevel;
//   final bool lumbarActive;
//
//   const _AnimatedLevelDisplayCard({
//     required this.isDark,
//     required this.lumbarLevel,
//     required this.lumbarActive,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedLevelDisplayCard> createState() =>
//       _AnimatedLevelDisplayCardState();
// }
//
// class _AnimatedLevelDisplayCardState extends State<_AnimatedLevelDisplayCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _glowController;
//
//   @override
//   void initState() {
//     super.initState();
//     _glowController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     );
//
//     if (widget.lumbarActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedLevelDisplayCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.lumbarActive != oldWidget.lumbarActive) {
//       if (widget.lumbarActive) {
//         _glowController.repeat(reverse: true);
//       } else {
//         _glowController.stop();
//         _glowController.reset();
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _glowController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//     final cardBg =
//     widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//
//     return AnimatedBuilder(
//       animation: _glowController,
//       builder: (context, child) {
//         final glowIntensity =
//         widget.lumbarActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(16),
//             boxShadow: widget.lumbarActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.lumbarActive
//                 ? Border.all(
//               color: Colors.blueAccent
//                   .withOpacity(0.3 + glowIntensity * 0.2),
//               width: 1.5,
//             )
//                 : null,
//           ),
//           padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
//           child: Row(
//             children: [
//               AnimatedContainer(
//                 duration: const Duration(milliseconds: 200),
//                 padding: const EdgeInsets.all(7),
//                 decoration: BoxDecoration(
//                   color: Colors.blueAccent.withOpacity(0.18),
//                   borderRadius: BorderRadius.circular(8),
//                   boxShadow: widget.lumbarActive
//                       ? [
//                     BoxShadow(
//                       color: Colors.blueAccent
//                           .withOpacity(0.3 + glowIntensity * 0.3),
//                       blurRadius: 8 + glowIntensity * 6,
//                       spreadRadius: 1 + glowIntensity * 2,
//                     ),
//                   ]
//                       : [],
//                 ),
//                 child: Transform.scale(
//                   scale:
//                   1.0 + (widget.lumbarActive ? glowIntensity * 0.1 : 0),
//                   child: Icon(
//                     Icons.sync_alt,
//                     color: widget.lumbarActive
//                         ? Colors.blueAccent
//                         : Colors.blueGrey,
//                     size: 26,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Current Lumbar Level',
//                       style: TextStyle(color: textColor.withOpacity(0.87)),
//                     ),
//                     const SizedBox(height: 4),
//                     Row(
//                       children: [
//                         Text(
//                           "Level ${widget.lumbarLevel}",
//                           style: TextStyle(
//                             color: textColor,
//                             fontSize: 24,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                         if (widget.lumbarActive) ...[
//                           const SizedBox(width: 10),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 8, vertical: 3),
//                             decoration: BoxDecoration(
//                               color: Colors.greenAccent.withOpacity(0.2),
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             child: Text(
//                               'ACTIVE',
//                               style: TextStyle(
//                                 color: Colors.greenAccent.shade400,
//                                 fontSize: 10,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//               // Level progress indicator
//               SizedBox(
//                 width: 50,
//                 height: 50,
//                 child: Stack(
//                   alignment: Alignment.center,
//                   children: [
//                     CircularProgressIndicator(
//                       value: widget.lumbarLevel / 5,
//                       strokeWidth: 4,
//                       backgroundColor: Colors.blueGrey.withOpacity(0.2),
//                       valueColor: AlwaysStoppedAnimation<Color>(
//                         widget.lumbarActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                       ),
//                     ),
//                     Text(
//                       '${widget.lumbarLevel}',
//                       style: TextStyle(
//                         color: widget.lumbarActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ============================================================================
// // ANIMATED SLIDER CARD (With Level Indicators like Suspension)
// // ============================================================================
// class _AnimatedSliderCard extends StatefulWidget {
//   final bool isDark;
//   final int lumbarLevel;
//   final bool lumbarActive;
//   final ValueChanged<double>? onChanged;
//
//   const _AnimatedSliderCard({
//     required this.isDark,
//     required this.lumbarLevel,
//     required this.lumbarActive,
//     this.onChanged,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedSliderCard> createState() => _AnimatedSliderCardState();
// }
//
// class _AnimatedSliderCardState extends State<_AnimatedSliderCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _glowController;
//
//   @override
//   void initState() {
//     super.initState();
//     _glowController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     );
//
//     if (widget.lumbarActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedSliderCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.lumbarActive != oldWidget.lumbarActive) {
//       if (widget.lumbarActive) {
//         _glowController.repeat(reverse: true);
//       } else {
//         _glowController.stop();
//         _glowController.reset();
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _glowController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg =
//     widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//
//     return AnimatedBuilder(
//       animation: _glowController,
//       builder: (context, child) {
//         final glowIntensity =
//         widget.lumbarActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(14),
//             boxShadow: widget.lumbarActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.lumbarActive
//                 ? Border.all(
//               color: Colors.blueAccent
//                   .withOpacity(0.3 + glowIntensity * 0.2),
//               width: 1.5,
//             )
//                 : null,
//           ),
//           padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Header with icon and title
//               Row(
//                 children: [
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: Colors.blueGrey.withOpacity(0.16),
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: widget.lumbarActive
//                           ? [
//                         BoxShadow(
//                           color: Colors.blueAccent
//                               .withOpacity(0.3 + glowIntensity * 0.3),
//                           blurRadius: 8 + glowIntensity * 6,
//                           spreadRadius: 1 + glowIntensity * 2,
//                         ),
//                       ]
//                           : [],
//                     ),
//                     child: Icon(
//                       Icons.tune,
//                       size: 20,
//                       color: widget.lumbarActive
//                           ? Colors.blueAccent
//                           : Colors.blueGrey,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     'Lumbar Level (0-5)',
//                     style: TextStyle(
//                       color: textColor,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 14),
//
//               // Slider with level display
//               Row(
//                 children: [
//                   Expanded(
//                     child: SliderTheme(
//                       data: SliderTheme.of(context).copyWith(
//                         activeTrackColor: widget.lumbarActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         inactiveTrackColor: Colors.blueGrey.withOpacity(0.3),
//                         thumbColor: widget.lumbarActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         overlayColor: Colors.blueAccent.withOpacity(0.2),
//                         trackHeight: 6,
//                         thumbShape: const RoundSliderThumbShape(
//                           enabledThumbRadius: 10,
//                         ),
//                       ),
//                       child: Slider(
//                         value: widget.lumbarLevel.toDouble(),
//                         min: 0,
//                         max: 5,
//                         divisions: 5,
//                         label: widget.lumbarLevel.toString(),
//                         onChanged:
//                         widget.lumbarActive ? widget.onChanged : null,
//                       ),
//                     ),
//                   ),
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 12, vertical: 6),
//                     decoration: BoxDecoration(
//                       color: widget.lumbarActive
//                           ? Colors.blueAccent.withOpacity(0.2)
//                           : Colors.blueGrey.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Text(
//                       widget.lumbarLevel.toString(),
//                       style: TextStyle(
//                         color: widget.lumbarActive
//                             ? Colors.blueAccent
//                             : textColor.withOpacity(0.5),
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 12),
//
//               // Level indicators (0-5 boxes) - Like Suspension Screen
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: List.generate(6, (index) {
//                   final isSelected = index == widget.lumbarLevel;
//                   final isPassed = index <= widget.lumbarLevel;
//
//                   return GestureDetector(
//                     onTap: widget.lumbarActive
//                         ? () {
//                       if (widget.onChanged != null) {
//                         widget.onChanged!(index.toDouble());
//                       }
//                     }
//                         : null,
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       width: 44,
//                       height: 32,
//                       decoration: BoxDecoration(
//                         color: isSelected
//                             ? Colors.blueAccent.withOpacity(0.3)
//                             : (isPassed && widget.lumbarActive
//                             ? Colors.blueAccent.withOpacity(0.1)
//                             : Colors.transparent),
//                         borderRadius: BorderRadius.circular(8),
//                         border: Border.all(
//                           color: isSelected
//                               ? Colors.blueAccent
//                               : (isPassed && widget.lumbarActive
//                               ? Colors.blueAccent.withOpacity(0.5)
//                               : Colors.blueGrey.withOpacity(0.3)),
//                           width: isSelected ? 2 : 1,
//                         ),
//                         boxShadow: isSelected && widget.lumbarActive
//                             ? [
//                           BoxShadow(
//                             color: Colors.blueAccent.withOpacity(0.3),
//                             blurRadius: 8,
//                             spreadRadius: 1,
//                           ),
//                         ]
//                             : [],
//                       ),
//                       child: Center(
//                         child: Text(
//                           '$index',
//                           style: TextStyle(
//                             color: isSelected
//                                 ? Colors.blueAccent
//                                 : (isPassed && widget.lumbarActive
//                                 ? Colors.blueAccent.withOpacity(0.7)
//                                 : textColor.withOpacity(0.5)),
//                             fontWeight: isSelected
//                                 ? FontWeight.bold
//                                 : FontWeight.normal,
//                             fontSize: 14,
//                           ),
//                         ),
//                       ),
//                     ),
//                   );
//                 }),
//               ),
//               const SizedBox(height: 8),
//
//               // Level labels
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     'Min',
//                     style: TextStyle(
//                       color: textColor.withOpacity(0.5),
//                       fontSize: 10,
//                     ),
//                   ),
//                   Text(
//                     'Comfort',
//                     style: TextStyle(
//                       color: textColor.withOpacity(0.5),
//                       fontSize: 10,
//                     ),
//                   ),
//                   Text(
//                     'Max',
//                     style: TextStyle(
//                       color: textColor.withOpacity(0.5),
//                       fontSize: 10,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ============================================================================
// // TOGGLE ICON CARD WITH ANIMATIONS
// // ============================================================================
// class _ToggleIconCard extends StatefulWidget {
//   final String label;
//   final String status;
//   final IconData icon;
//   final bool isEnabled;
//   final bool isDark;
//   final _ToggleType type;
//   final ValueChanged<bool>? onChanged;
//   final bool isDisabled;
//
//   const _ToggleIconCard({
//     required this.label,
//     required this.status,
//     required this.icon,
//     required this.isEnabled,
//     required this.isDark,
//     required this.type,
//     this.onChanged,
//     this.isDisabled = false,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_ToggleIconCard> createState() => _ToggleIconCardState();
// }
//
// class _ToggleIconCardState extends State<_ToggleIconCard>
//     with TickerProviderStateMixin {
//   // Icon animation controller
//   late AnimationController _iconController;
//
//   // Popup effect animation controller
//   late AnimationController _popupController;
//   late Animation<double> _scaleAnimation;
//   late Animation<double> _glowAnimation;
//   late Animation<double> _elevationAnimation;
//
//   // Cancellable timer for popup delay
//   Timer? _popupTimer;
//
//   @override
//   void initState() {
//     super.initState();
//
//     // Icon animation controller
//     _iconController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 3),
//     );
//
//     // Popup animation controller
//     _popupController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400),
//     );
//
//     _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
//       CurvedAnimation(parent: _popupController, curve: Curves.easeOutBack),
//     );
//
//     _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _popupController, curve: Curves.easeOut),
//     );
//
//     _elevationAnimation = Tween<double>(begin: 0.0, end: 20.0).animate(
//       CurvedAnimation(parent: _popupController, curve: Curves.easeOut),
//     );
//
//     if (widget.isEnabled) {
//       _iconController.repeat();
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _ToggleIconCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isEnabled != oldWidget.isEnabled) {
//       if (widget.isEnabled) {
//         _iconController.repeat();
//         // Trigger popup effect when turned ON
//         _triggerPopupEffect();
//       } else {
//         _iconController.stop();
//         // Cancel timer and reset popup when turning off
//         _popupTimer?.cancel();
//         _popupController.reset();
//       }
//     }
//   }
//
//   // Safe popup effect with cancellable Timer
//   void _triggerPopupEffect() {
//     // Cancel any existing timer first
//     _popupTimer?.cancel();
//
//     _popupController.forward().then((_) {
//       // Check mounted before starting timer
//       if (!mounted) return;
//
//       _popupTimer = Timer(const Duration(milliseconds: 1500), () {
//         // Double-check mounted before reversing
//         if (mounted && widget.isEnabled) {
//           _popupController.reverse();
//         }
//       });
//     });
//   }
//
//   @override
//   void dispose() {
//     // Cancel timer FIRST before disposing controllers
//     _popupTimer?.cancel();
//     _popupTimer = null;
//
//     _iconController.dispose();
//     _popupController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg =
//     widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//     final disabledColor = widget.isDark
//         ? Colors.blueGrey.withOpacity(0.5)
//         : Colors.grey.withOpacity(0.6);
//
//     // Determine accent color based on type
//     final accentColor = widget.type == _ToggleType.compressor
//         ? Colors.blueAccent
//         : Colors.tealAccent;
//
//     return AnimatedBuilder(
//       animation: _popupController,
//       builder: (context, child) {
//         final bool isPopupActive = _popupController.value > 0;
//
//         return Transform.scale(
//           scale: _scaleAnimation.value,
//           child: AnimatedContainer(
//             duration: const Duration(milliseconds: 250),
//             curve: Curves.easeInOut,
//             decoration: BoxDecoration(
//               color: widget.isDisabled ? cardBg.withOpacity(0.6) : cardBg,
//               borderRadius: BorderRadius.circular(16),
//               boxShadow: [
//                 // Normal shadow when enabled
//                 if (widget.isEnabled && !isPopupActive)
//                   BoxShadow(
//                     color: accentColor.withOpacity(0.12),
//                     blurRadius: 18,
//                     spreadRadius: 1,
//                   ),
//                 // Enhanced popup glow shadow
//                 if (isPopupActive)
//                   BoxShadow(
//                     color: accentColor
//                         .withOpacity(0.3 + (_glowAnimation.value * 0.4)),
//                     blurRadius: 25 + (_elevationAnimation.value),
//                     spreadRadius: 3 + (_glowAnimation.value * 5),
//                   ),
//                 if (isPopupActive)
//                   BoxShadow(
//                     color: accentColor.withOpacity(0.2 * _glowAnimation.value),
//                     blurRadius: 40,
//                     spreadRadius: 8,
//                   ),
//               ],
//               border: Border.all(
//                 color: isPopupActive
//                     ? accentColor.withOpacity(0.8)
//                     : (widget.isEnabled
//                     ? accentColor.withOpacity(0.4)
//                     : Colors.transparent),
//                 width: isPopupActive ? 2.5 : 1.5,
//               ),
//             ),
//             padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
//             child: Row(
//               children: [
//                 AnimatedBuilder(
//                   animation: _iconController,
//                   builder: (context, child) {
//                     Widget iconWidget = Icon(
//                       widget.icon,
//                       size: 22,
//                       color: widget.isDisabled
//                           ? disabledColor
//                           : (widget.isEnabled ? accentColor : Colors.blueGrey),
//                     );
//
//                     // Compressor: Pulsing/breathing effect when active
//                     if (widget.type == _ToggleType.compressor &&
//                         widget.isEnabled) {
//                       final pulse =
//                           0.9 + (sin(_iconController.value * pi * 2) * 0.1);
//                       iconWidget = Transform.scale(
//                         scale: pulse,
//                         child: Icon(
//                           widget.icon,
//                           size: 22,
//                           color: accentColor,
//                         ),
//                       );
//                     }
//
//                     // Valve: Rotation effect when active (like opening/closing)
//                     if (widget.type == _ToggleType.valve && widget.isEnabled) {
//                       final wobble =
//                           sin(_iconController.value * pi * 4) * 0.15;
//                       iconWidget = Transform.rotate(
//                         angle: wobble,
//                         child: Icon(
//                           widget.icon,
//                           size: 22,
//                           color: accentColor,
//                         ),
//                       );
//                     }
//
//                     // Extra scale and glow during popup
//                     final popupIconScale = 1.0 + (_glowAnimation.value * 0.15);
//
//                     return Transform.scale(
//                       scale: popupIconScale,
//                       child: Container(
//                         padding: const EdgeInsets.all(7),
//                         margin: const EdgeInsets.only(right: 14),
//                         decoration: BoxDecoration(
//                           color: Colors.blueGrey.withOpacity(0.16),
//                           borderRadius: BorderRadius.circular(8),
//                           boxShadow: [
//                             if (widget.isEnabled)
//                               BoxShadow(
//                                 color: accentColor.withOpacity(
//                                     0.5 + (_glowAnimation.value * 0.3)),
//                                 blurRadius: 12 + (_glowAnimation.value * 10),
//                                 spreadRadius: 2 + (_glowAnimation.value * 3),
//                               ),
//                           ],
//                         ),
//                         child: iconWidget,
//                       ),
//                     );
//                   },
//                 ),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // Animated text during popup
//                       AnimatedDefaultTextStyle(
//                         duration: const Duration(milliseconds: 200),
//                         style: TextStyle(
//                           color: widget.isDisabled ? disabledColor : textColor,
//                           fontWeight: FontWeight.w700,
//                           fontSize: isPopupActive ? 15 : 14,
//                         ),
//                         child: Text(widget.label),
//                       ),
//                       const SizedBox(height: 5),
//                       AnimatedSwitcher(
//                         duration: const Duration(milliseconds: 200),
//                         child: Text(
//                           // Show "Activated!" during popup
//                           isPopupActive
//                               ? '✓ Activated!'
//                               : 'Status: ${widget.status}',
//                           key:
//                           ValueKey(isPopupActive ? 'popup' : widget.status),
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: isPopupActive
//                                 ? accentColor
//                                 : (widget.isDisabled
//                                 ? disabledColor.withOpacity(0.7)
//                                 : textColor.withOpacity(0.5)),
//                             fontWeight: isPopupActive
//                                 ? FontWeight.w600
//                                 : FontWeight.normal,
//                           ),
//                         ),
//                       ),
//                       // Show disabled hint when lumbar is active
//                       if (widget.isDisabled)
//                         Padding(
//                           padding: const EdgeInsets.only(top: 4),
//                           child: Text(
//                             'Disable compressor first',
//                             style: TextStyle(
//                               fontSize: 10,
//                               color: Colors.orange.withOpacity(0.8),
//                               fontStyle: FontStyle.italic,
//                             ),
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 Switch(
//                   value: widget.isEnabled,
//                   onChanged: widget.isDisabled ? null : widget.onChanged,
//                   activeColor: accentColor,
//                   inactiveThumbColor:
//                   widget.isDisabled ? disabledColor : Colors.blueGrey,
//                   inactiveTrackColor: widget.isDisabled
//                       ? Colors.grey.shade800.withOpacity(0.3)
//                       : Colors.grey.shade600.withOpacity(0.5),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
// }












import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_seat_solutions/Services/seatDataService.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';

// Toggle type enum for different animations
enum _ToggleType {
  compressor,
  valve
}

class LumbarScreen extends StatefulWidget {
  final bool isDark;
  final int initialPressure;
  final bool mqttConnected;
  final MQTTService mqttService;

  final bool lumbarCompressorActive;
  final bool valve1Active;
  final bool valve2Active;

  /// Callbacks to inform Dashboard about toggle state changes
  final Function(bool) onLumbarCompressorToggle;
  final Function(bool) onValve1Toggle;
  final Function(bool) onValve2Toggle;
  final BLEService bluetoothService;

  // Lumbar level notifier (0–5) from Dashboard
  final ValueNotifier<int> lumbarLevelNotifier;

  const LumbarScreen({
    Key? key,
    required this.isDark,
    this.initialPressure = 30,
    required this.mqttConnected,
    required this.mqttService,
    required this.lumbarCompressorActive,
    required this.valve1Active,
    required this.valve2Active,
    required this.onLumbarCompressorToggle,
    required this.onValve1Toggle,
    required this.onValve2Toggle,
    required this.lumbarLevelNotifier,
    required this.bluetoothService
  }) : super(key: key);

  @override
  State<LumbarScreen> createState() => _LumbarScreenState();
}

class _LumbarScreenState extends State<LumbarScreen>
    with SingleTickerProviderStateMixin {
  late int pressure;
  late bool lumbarActive;
  late bool valve1Active;
  late bool valve2Active;

  // Valve levels kept local as before
  double valve1Level = 0;
  double valve2Level = 0;

  // Local cache of lumbar level (0–5), but source of truth is ValueNotifier
  int lumbarLevel = 0;

  late AnimationController _controller;
  late Animation<double> _animation;

  // Flag to prevent duplicate publishing
  bool _isInternalUpdate = false;
  final _seat = SeatDataService.instance;
  @override
  void initState() {
    super.initState();
    pressure = widget.initialPressure;
    lumbarActive = widget.lumbarCompressorActive;
    valve1Active = widget.valve1Active;
    valve2Active = widget.valve2Active;

    // Initialize level from notifier
    lumbarLevel = widget.lumbarLevelNotifier.value.clamp(0, 5);

    // Listen to changes from voice assistant or other sources
    widget.lumbarLevelNotifier.addListener(_onLumbarLevelChanged);

    _seat.lumbarCompressorNotifier
        .addListener(_onLumbarFeedback);
    _seat.lumbarValve2Notifier.addListener(_onValve1Feedback);
    _seat.lumbarValve3Notifier.addListener(_onValve2Feedback);

    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: _pressureLevel(pressure),
      end: _pressureLevel(pressure),
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  void _onLumbarLevelChanged() {
    if (!mounted) return;
    setState(() {
      lumbarLevel = widget.lumbarLevelNotifier.value.clamp(0, 5);
    });
  }

  void _onLumbarFeedback() {
    final feedbackVal = _seat.lumbarCompressorNotifier.value;

    if (!mounted) return;

    if (!feedbackVal) {
      setState(() {
        lumbarActive = false;
      });
      widget.onLumbarCompressorToggle(false);
    }
  }

  void _onValve1Feedback() {
    final feedbackVal = _seat.lumbarValve2Notifier.value;

    if (!mounted) return;

    if (!feedbackVal) {
      setState(() {
        valve1Active = false;
      });
      widget.onValve1Toggle(false);
    }
  }

  void _onValve2Feedback() {
    final feedbackVal = _seat.lumbarValve3Notifier.value;

    if (!mounted) return;

    if (!feedbackVal) {
      setState(() {
        valve2Active = false;
      });
      widget.onValve2Toggle(false);
    }
  }

  @override
  void didUpdateWidget(covariant LumbarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Only publish if this is NOT an internal update (i.e., it's from personalization load)
    // Internal updates are triggered by manual toggle or voice commands
    if (widget.lumbarCompressorActive != oldWidget.lumbarCompressorActive) {
      setState(() {
        lumbarActive = widget.lumbarCompressorActive;
      });
      if (!_isInternalUpdate) {
        _publishLumbarCompressor(lumbarActive);
      }
    }

    if (widget.valve1Active != oldWidget.valve1Active) {
      setState(() {
        valve1Active = widget.valve1Active;
      });
      if (!_isInternalUpdate) {
        _publishValve1(valve1Active);
      }
    }

    if (widget.valve2Active != oldWidget.valve2Active) {
      setState(() {
        valve2Active = widget.valve2Active;
      });
      if (!_isInternalUpdate) {
        _publishValve2(valve2Active);
      }
    }

    // Reset the flag after processing
    _isInternalUpdate = false;
  }

  double _pressureLevel(int value) => (value.clamp(0, 100)) / 100;

  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId') ?? 0;
    return userId;
  }

  Future<void> _publishLumbarCompressor(bool val) async {
    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService
          .publishMessage('seat/lumbar/compressor2', message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/lumbar/compressor2",
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
  }

  Future<void> _publishValve1(bool val) async {
    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService.publishMessage('seat/lumbar/valve2', message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/lumbar/valve2",
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
  }

  Future<void> _publishValve2(bool val) async {
    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService.publishMessage('seat/lumbar/valve3', message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/lumbar/valve3",
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
  }

  // Publish lumbar level (0–5) on adjustment topic
  Future<void> _publishLumbarAdjustment(int level) async {
    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": level,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService.publishMessage(
        'seat/lumbar/compressor2/adjustment',
        message,
      );
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/lumbar/compressor2/adjustment",
        "value": level,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
  }

  void _updateLumbar(bool value) {
    _isInternalUpdate = true; // Set flag before callback
    setState(() {
      lumbarActive = value;
      if (lumbarActive) {
        valve1Active = false;
        valve2Active = false;
        // Publish OFF signals for both valves
        _publishValve1(false);
        _publishValve2(false);
      }
    });
    widget.onLumbarCompressorToggle(value);
    _publishLumbarCompressor(value);
  }

  void _updateValve1(bool value) {
    _isInternalUpdate = true; // Set flag before callback
    setState(() {
      valve1Active = value;
    });
    widget.onValve1Toggle(value);
    _publishValve1(value);
  }

  void _updateValve2(bool value) {
    _isInternalUpdate = true; // Set flag before callback
    setState(() {
      valve2Active = value;
    });
    widget.onValve2Toggle(value);
    _publishValve2(value);
  }

  // Update lumbar level from slider (0–5)
  void _updateLumbarLevel(double value) {
    final intLevel = value.round().clamp(0, 5);
    // Update notifier so Dashboard and voice assistant stay in sync
    widget.lumbarLevelNotifier.value = intLevel;
    setState(() {
      lumbarLevel = intLevel;
    });
    // Publish adjustment MQTT
    _publishLumbarAdjustment(intLevel);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;

    String connectionLabel;
    Color connectionColor;

    if (widget.mqttConnected) {
      connectionLabel = "Server Connected";
      connectionColor = isDark ? Colors.greenAccent : Colors.green.shade900;
    } else if (widget.bluetoothService.connectionState ==
        BluetoothConnectionState.connected) {
      connectionLabel = "Bluetooth Connected";
      connectionColor = isDark ? Colors.blueAccent : Colors.blue.shade900;
    } else {
      connectionLabel = "Offline Mode";
      connectionColor = isDark ? Colors.orangeAccent : Colors.orange.shade900;
    }

    return Theme(
      data: isDark ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: isDark
                ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F1A2B), Color(0xFF0C2438)],
            )
                : const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Colors.blueAccent],
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with connection status
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Lumbar Support",
                              style: TextStyle(
                                color: textColor,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "SmartSeat - Always ready",
                              style: TextStyle(
                                color: textColor.withOpacity(0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: connectionColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        child: Row(
                          children: [
                            Icon(
                              widget.mqttConnected
                                  ? Icons.wifi
                                  : (widget.bluetoothService.connectionState ==
                                  BluetoothConnectionState.connected
                                  ? Icons.bluetooth_connected
                                  : Icons.phonelink_off),
                              color: Colors.white,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              connectionLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Section Label
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                      'Compression System',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Lumbar Compressor toggle card with animation
                  _ToggleIconCard(
                    label: 'Lumbar Compressor',
                    status: lumbarActive ? 'Active' : 'Inactive',
                    icon: Icons.chair_alt_outlined,
                    isEnabled: lumbarActive,
                    isDark: isDark,
                    type: _ToggleType.compressor,
                    onChanged: _updateLumbar,
                  ),
                  const SizedBox(height: 18),

                  // Current Level Display Card
                  _AnimatedLevelDisplayCard(
                    isDark: isDark,
                    lumbarLevel: lumbarLevel,
                    lumbarActive: lumbarActive,
                  ),
                  const SizedBox(height: 12),

                  // Lumbar level slider (0–5) with animated container and level indicators
                  _AnimatedSliderCard(
                    isDark: isDark,
                    lumbarLevel: lumbarLevel,
                    lumbarActive: lumbarActive,
                    onChanged: _updateLumbarLevel,
                  ),
                  const SizedBox(height: 24),

                  // Section Label for Valves
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                      'Valve Control',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Valve 1 toggle card with animation
                  _ToggleIconCard(
                    label: 'Valve 1',
                    status: valve1Active ? 'Open' : 'Closed',
                    icon: Icons.toggle_on_outlined,
                    isEnabled: valve1Active,
                    isDark: isDark,
                    type: _ToggleType.valve,
                    onChanged: !lumbarActive ? _updateValve1 : null,
                    isDisabled: lumbarActive,
                  ),
                  const SizedBox(height: 12),

                  // Valve 2 toggle card with animation
                  _ToggleIconCard(
                    label: 'Valve 2',
                    status: valve2Active ? 'Open' : 'Closed',
                    icon: Icons.toggle_off_outlined,
                    isEnabled: valve2Active,
                    isDark: isDark,
                    type: _ToggleType.valve,
                    onChanged: !lumbarActive ? _updateValve2 : null,
                    isDisabled: lumbarActive,
                  ),
                  const SizedBox(height: 22),

                  // Offline mode banner
                  if (!widget.mqttConnected &&
                      widget.bluetoothService.connectionState !=
                          BluetoothConnectionState.connected)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.orange.shade900.withOpacity(0.3)
                            : Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? Colors.orangeAccent.withOpacity(0.5)
                              : Colors.orange.shade300,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: Colors.orange.shade700, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Offline mode: Controls available but not connected. Commands will be queued.',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.orange.shade200
                                    : Colors.orange.shade900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    widget.lumbarLevelNotifier.removeListener(_onLumbarLevelChanged);
    _seat.lumbarCompressorNotifier
        .removeListener(_onLumbarFeedback);
    _seat.lumbarValve2Notifier.removeListener(_onValve1Feedback);
    _seat.lumbarValve3Notifier.removeListener(_onValve2Feedback);
    super.dispose();
  }
}

// ============================================================================
// ANIMATED LEVEL DISPLAY CARD (Shows current level like Suspension)
// ============================================================================
class _AnimatedLevelDisplayCard extends StatefulWidget {
  final bool isDark;
  final int lumbarLevel;
  final bool lumbarActive;

  const _AnimatedLevelDisplayCard({
    required this.isDark,
    required this.lumbarLevel,
    required this.lumbarActive,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedLevelDisplayCard> createState() =>
      _AnimatedLevelDisplayCardState();
}

class _AnimatedLevelDisplayCardState extends State<_AnimatedLevelDisplayCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.lumbarActive) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedLevelDisplayCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.lumbarActive != oldWidget.lumbarActive) {
      if (widget.lumbarActive) {
        _glowController.repeat(reverse: true);
      } else {
        _glowController.stop();
        _glowController.reset();
      }
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final cardBg =
    widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final glowIntensity =
        widget.lumbarActive ? _glowController.value : 0.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.lumbarActive
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.15 + glowIntensity * 0.1),
                blurRadius: 12 + glowIntensity * 8,
                spreadRadius: 1 + glowIntensity * 2,
              ),
            ]
                : [],
            border: widget.lumbarActive
                ? Border.all(
              color: Colors.blueAccent
                  .withOpacity(0.3 + glowIntensity * 0.2),
              width: 1.5,
            )
                : null,
          ),
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: widget.lumbarActive
                      ? [
                    BoxShadow(
                      color: Colors.blueAccent
                          .withOpacity(0.3 + glowIntensity * 0.3),
                      blurRadius: 8 + glowIntensity * 6,
                      spreadRadius: 1 + glowIntensity * 2,
                    ),
                  ]
                      : [],
                ),
                child: Transform.scale(
                  scale:
                  1.0 + (widget.lumbarActive ? glowIntensity * 0.1 : 0),
                  child: Icon(
                    Icons.sync_alt,
                    color: widget.lumbarActive
                        ? Colors.blueAccent
                        : Colors.blueGrey,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Lumbar Level',
                      style: TextStyle(color: textColor.withOpacity(0.87)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          "Level ${widget.lumbarLevel}",
                          style: TextStyle(
                            color: textColor,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (widget.lumbarActive) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ACTIVE',
                              style: TextStyle(
                                color: Colors.greenAccent.shade400,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Level progress indicator
              SizedBox(
                width: 50,
                height: 50,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: widget.lumbarLevel / 5,
                      strokeWidth: 4,
                      backgroundColor: Colors.blueGrey.withOpacity(0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.lumbarActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                      ),
                    ),
                    Text(
                      '${widget.lumbarLevel}',
                      style: TextStyle(
                        color: widget.lumbarActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED SLIDER CARD (With Level Indicators like Suspension)
// ============================================================================
class _AnimatedSliderCard extends StatefulWidget {
  final bool isDark;
  final int lumbarLevel;
  final bool lumbarActive;
  final ValueChanged<double>? onChanged;

  const _AnimatedSliderCard({
    required this.isDark,
    required this.lumbarLevel,
    required this.lumbarActive,
    this.onChanged,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedSliderCard> createState() => _AnimatedSliderCardState();
}

class _AnimatedSliderCardState extends State<_AnimatedSliderCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.lumbarActive) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedSliderCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.lumbarActive != oldWidget.lumbarActive) {
      if (widget.lumbarActive) {
        _glowController.repeat(reverse: true);
      } else {
        _glowController.stop();
        _glowController.reset();
      }
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
    widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final glowIntensity =
        widget.lumbarActive ? _glowController.value : 0.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: widget.lumbarActive
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.15 + glowIntensity * 0.1),
                blurRadius: 12 + glowIntensity * 8,
                spreadRadius: 1 + glowIntensity * 2,
              ),
            ]
                : [],
            border: widget.lumbarActive
                ? Border.all(
              color: Colors.blueAccent
                  .withOpacity(0.3 + glowIntensity * 0.2),
              width: 1.5,
            )
                : null,
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon and title
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: widget.lumbarActive
                          ? [
                        BoxShadow(
                          color: Colors.blueAccent
                              .withOpacity(0.3 + glowIntensity * 0.3),
                          blurRadius: 8 + glowIntensity * 6,
                          spreadRadius: 1 + glowIntensity * 2,
                        ),
                      ]
                          : [],
                    ),
                    child: Icon(
                      Icons.tune,
                      size: 20,
                      color: widget.lumbarActive
                          ? Colors.blueAccent
                          : Colors.blueGrey,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Lumbar Level (0-5)',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Slider with level display
              Row(
                children: [
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: widget.lumbarActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                        inactiveTrackColor: Colors.blueGrey.withOpacity(0.3),
                        thumbColor: widget.lumbarActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                        overlayColor: Colors.blueAccent.withOpacity(0.2),
                        trackHeight: 6,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 10,
                        ),
                      ),
                      child: Slider(
                        value: widget.lumbarLevel.toDouble(),
                        min: 0,
                        max: 5,
                        divisions: 5,
                        label: widget.lumbarLevel.toString(),
                        onChanged:
                        widget.lumbarActive ? widget.onChanged : null,
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.lumbarActive
                          ? Colors.blueAccent.withOpacity(0.2)
                          : Colors.blueGrey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.lumbarLevel.toString(),
                      style: TextStyle(
                        color: widget.lumbarActive
                            ? Colors.blueAccent
                            : textColor.withOpacity(0.5),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Level indicators (0-5 boxes) - Like Suspension Screen
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  final isSelected = index == widget.lumbarLevel;
                  final isPassed = index <= widget.lumbarLevel;

                  return GestureDetector(
                    onTap: widget.lumbarActive
                        ? () {
                      if (widget.onChanged != null) {
                        widget.onChanged!(index.toDouble());
                      }
                    }
                        : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.blueAccent.withOpacity(0.3)
                            : (isPassed && widget.lumbarActive
                            ? Colors.blueAccent.withOpacity(0.1)
                            : Colors.transparent),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? Colors.blueAccent
                              : (isPassed && widget.lumbarActive
                              ? Colors.blueAccent.withOpacity(0.5)
                              : Colors.blueGrey.withOpacity(0.3)),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected && widget.lumbarActive
                            ? [
                          BoxShadow(
                            color: Colors.blueAccent.withOpacity(0.3),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          '$index',
                          style: TextStyle(
                            color: isSelected
                                ? Colors.blueAccent
                                : (isPassed && widget.lumbarActive
                                ? Colors.blueAccent.withOpacity(0.7)
                                : textColor.withOpacity(0.5)),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),

              // Level labels
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Min',
                    style: TextStyle(
                      color: textColor.withOpacity(0.5),
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    'Comfort',
                    style: TextStyle(
                      color: textColor.withOpacity(0.5),
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    'Max',
                    style: TextStyle(
                      color: textColor.withOpacity(0.5),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// TOGGLE ICON CARD WITH ANIMATIONS
// ============================================================================
class _ToggleIconCard extends StatefulWidget {
  final String label;
  final String status;
  final IconData icon;
  final bool isEnabled;
  final bool isDark;
  final _ToggleType type;
  final ValueChanged<bool>? onChanged;
  final bool isDisabled;

  const _ToggleIconCard({
    required this.label,
    required this.status,
    required this.icon,
    required this.isEnabled,
    required this.isDark,
    required this.type,
    this.onChanged,
    this.isDisabled = false,
    Key? key,
  }) : super(key: key);

  @override
  State<_ToggleIconCard> createState() => _ToggleIconCardState();
}

class _ToggleIconCardState extends State<_ToggleIconCard>
    with TickerProviderStateMixin {
  // Icon animation controller
  late AnimationController _iconController;

  // Popup effect animation controller
  late AnimationController _popupController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _elevationAnimation;

  // Cancellable timer for popup delay
  Timer? _popupTimer;

  @override
  void initState() {
    super.initState();

    // Icon animation controller
    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    // Popup animation controller
    _popupController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _popupController, curve: Curves.easeOutBack),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _popupController, curve: Curves.easeOut),
    );

    _elevationAnimation = Tween<double>(begin: 0.0, end: 20.0).animate(
      CurvedAnimation(parent: _popupController, curve: Curves.easeOut),
    );

    if (widget.isEnabled) {
      _iconController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _ToggleIconCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isEnabled != oldWidget.isEnabled) {
      if (widget.isEnabled) {
        _iconController.repeat();
        // Trigger popup effect when turned ON
        _triggerPopupEffect();
      } else {
        _iconController.stop();
        // Cancel timer and reset popup when turning off
        _popupTimer?.cancel();
        _popupController.reset();
      }
    }
  }

  // Safe popup effect with cancellable Timer
  void _triggerPopupEffect() {
    // Cancel any existing timer first
    _popupTimer?.cancel();

    _popupController.forward().then((_) {
      // Check mounted before starting timer
      if (!mounted) return;

      _popupTimer = Timer(const Duration(milliseconds: 1500), () {
        // Double-check mounted before reversing
        if (mounted && widget.isEnabled) {
          _popupController.reverse();
        }
      });
    });
  }

  @override
  void dispose() {
    // Cancel timer FIRST before disposing controllers
    _popupTimer?.cancel();
    _popupTimer = null;

    _iconController.dispose();
    _popupController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
    widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final disabledColor = widget.isDark
        ? Colors.blueGrey.withOpacity(0.5)
        : Colors.grey.withOpacity(0.6);

    // Determine accent color based on type
    final accentColor = widget.type == _ToggleType.compressor
        ? Colors.blueAccent
        : Colors.tealAccent;

    return AnimatedBuilder(
      animation: _popupController,
      builder: (context, child) {
        final bool isPopupActive = _popupController.value > 0;

        return Transform.scale(
          scale: _scaleAnimation.value,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: widget.isDisabled ? cardBg.withOpacity(0.6) : cardBg,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                // Normal shadow when enabled
                if (widget.isEnabled && !isPopupActive)
                  BoxShadow(
                    color: accentColor.withOpacity(0.12),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                // Enhanced popup glow shadow
                if (isPopupActive)
                  BoxShadow(
                    color: accentColor
                        .withOpacity(0.3 + (_glowAnimation.value * 0.4)),
                    blurRadius: 25 + (_elevationAnimation.value),
                    spreadRadius: 3 + (_glowAnimation.value * 5),
                  ),
                if (isPopupActive)
                  BoxShadow(
                    color: accentColor.withOpacity(0.2 * _glowAnimation.value),
                    blurRadius: 40,
                    spreadRadius: 8,
                  ),
              ],
              border: Border.all(
                color: isPopupActive
                    ? accentColor.withOpacity(0.8)
                    : (widget.isEnabled
                    ? accentColor.withOpacity(0.4)
                    : Colors.transparent),
                width: isPopupActive ? 2.5 : 1.5,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _iconController,
                  builder: (context, child) {
                    Widget iconWidget = Icon(
                      widget.icon,
                      size: 22,
                      color: widget.isDisabled
                          ? disabledColor
                          : (widget.isEnabled ? accentColor : Colors.blueGrey),
                    );

                    // Compressor: Pulsing/breathing effect when active
                    if (widget.type == _ToggleType.compressor &&
                        widget.isEnabled) {
                      final pulse =
                          0.9 + (sin(_iconController.value * pi * 2) * 0.1);
                      iconWidget = Transform.scale(
                        scale: pulse,
                        child: Icon(
                          widget.icon,
                          size: 22,
                          color: accentColor,
                        ),
                      );
                    }

                    // Valve: Rotation effect when active (like opening/closing)
                    if (widget.type == _ToggleType.valve && widget.isEnabled) {
                      final wobble =
                          sin(_iconController.value * pi * 4) * 0.15;
                      iconWidget = Transform.rotate(
                        angle: wobble,
                        child: Icon(
                          widget.icon,
                          size: 22,
                          color: accentColor,
                        ),
                      );
                    }

                    // Extra scale and glow during popup
                    final popupIconScale = 1.0 + (_glowAnimation.value * 0.15);

                    return Transform.scale(
                      scale: popupIconScale,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        margin: const EdgeInsets.only(right: 14),
                        decoration: BoxDecoration(
                          color: Colors.blueGrey.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            if (widget.isEnabled)
                              BoxShadow(
                                color: accentColor.withOpacity(
                                    0.5 + (_glowAnimation.value * 0.3)),
                                blurRadius: 12 + (_glowAnimation.value * 10),
                                spreadRadius: 2 + (_glowAnimation.value * 3),
                              ),
                          ],
                        ),
                        child: iconWidget,
                      ),
                    );
                  },
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Animated text during popup
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          color: widget.isDisabled ? disabledColor : textColor,
                          fontWeight: FontWeight.w700,
                          fontSize: isPopupActive ? 15 : 14,
                        ),
                        child: Text(widget.label),
                      ),
                      const SizedBox(height: 5),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          // Show "Activated!" during popup
                          isPopupActive
                              ? '✓ Activated!'
                              : 'Status: ${widget.status}',
                          key:
                          ValueKey(isPopupActive ? 'popup' : widget.status),
                          style: TextStyle(
                            fontSize: 12,
                            color: isPopupActive
                                ? accentColor
                                : (widget.isDisabled
                                ? disabledColor.withOpacity(0.7)
                                : textColor.withOpacity(0.5)),
                            fontWeight: isPopupActive
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      // Show disabled hint when lumbar is active
                      if (widget.isDisabled)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Disable compressor first',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.orange.withOpacity(0.8),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Switch(
                  value: widget.isEnabled,
                  onChanged: widget.isDisabled ? null : widget.onChanged,
                  activeColor: accentColor,
                  inactiveThumbColor:
                  widget.isDisabled ? disabledColor : Colors.blueGrey,
                  inactiveTrackColor: widget.isDisabled
                      ? Colors.grey.shade800.withOpacity(0.3)
                      : Colors.grey.shade600.withOpacity(0.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}