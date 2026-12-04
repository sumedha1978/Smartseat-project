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
// import 'package:smart_seat_solutions/sharedFiles/suspension_history_chart.dart';
//
// // Toggle type enum for different animations
// enum _ToggleType {
//   compressor,
//   valve
// }
//
// class SuspensionScreen extends StatefulWidget {
//   final bool isDark;
//   final double initialCompressorLevel;
//   final double initialValveLevel;
//   final bool mqttConnected;
//   final MQTTService mqttService;
//   final ValueNotifier<double> suspensionPercentNotifier;
//   final ValueNotifier<double> distanceNotifier;
//
//   final bool compressorActive;
//   final bool valveActive;
//
//   final ValueChanged<bool> onCompressorStatusChanged;
//   final ValueChanged<bool> onValveStatusChanged;
//   final BLEService bluetoothService;
//
//   const SuspensionScreen({
//     Key? key,
//     required this.isDark,
//     this.initialCompressorLevel = 50,
//     this.initialValveLevel = 0,
//     required this.mqttConnected,
//     required this.mqttService,
//     required this.suspensionPercentNotifier,
//     required this.distanceNotifier,
//     required this.compressorActive,
//     required this.valveActive,
//     required this.onCompressorStatusChanged,
//     required this.onValveStatusChanged,
//     required this.bluetoothService,
//   }) : super(key: key);
//
//   @override
//   State<SuspensionScreen> createState() => _SuspensionScreenState();
// }
//
// class _SuspensionScreenState extends State<SuspensionScreen>
//     with SingleTickerProviderStateMixin {
//   late bool compressorActive;
//   late double valveLevel;
//   late bool valveActive;
//
//   late AnimationController _controller;
//   late Animation<double> _seatHeightAnimation;
//
//   List<double> compressorHistory = [];
//   List<double> distanceHistory = [];
//   List<String> timestampHistory = [];
//
//   // Dropdown values 0 to 5 by step 1
//   final List<int> dropdownValues = List.generate(6, (index) => index);
//   late int selectedDropdownValue;
//
//   // Internal flags to prevent duplicate publishing on programmatic changes
//   bool _isInternalCompressorUpdate = false;
//   bool _isInternalValveUpdate = false;
//
//   @override
//   void initState() {
//     super.initState();
//
//     // Clamp initial compressor value within slider range (0 to 5)
//     final currentVal = widget.suspensionPercentNotifier.value;
//     if (currentVal < 0 || currentVal > 5) {
//       widget.suspensionPercentNotifier.value = 0;
//     }
//
//     valveLevel = widget.initialValveLevel;
//     compressorActive = widget.compressorActive;
//     valveActive = widget.valveActive;
//
//     // Initialize dropdown selection with current compressor level clamped to nearest dropdown value
//     selectedDropdownValue =
//         _nearestDropdownValue(widget.suspensionPercentNotifier.value);
//
//     compressorHistory = List<double>.generate(
//         10, (_) => widget.suspensionPercentNotifier.value)
//         .toList();
//     distanceHistory = List<double>.generate(
//         10, (_) => widget.mqttService.seatHeightNotifier.value)
//         .toList();
//     timestampHistory = List<String>.generate(
//       10,
//           (_) => DateTime.now().toIso8601String().substring(11, 19),
//     );
//
//     widget.mqttService.connectionStatusNotifier
//         .addListener(_updateConnectionStatus);
//     widget.mqttService.seatHeightNotifier.addListener(_onSeatHeightChanged);
//
//     widget.mqttService.suspensionCompressorNotifier
//         .addListener(_onCompressorFeedback);
//     widget.mqttService.suspensionValveNotifier.addListener(_onValveFeedback);
//
//     _controller = AnimationController(
//       duration: const Duration(milliseconds: 700),
//       vsync: this,
//     );
//     _seatHeightAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
//     );
//   }
//
//   int _nearestDropdownValue(double value) {
//     int nearest = dropdownValues.first;
//     int smallestDiff = (value - nearest).abs().toInt();
//     for (int val in dropdownValues) {
//       int diff = (value - val).abs().toInt();
//       if (diff < smallestDiff) {
//         nearest = val;
//         smallestDiff = diff;
//       }
//     }
//     return nearest;
//   }
//
//   void _onSeatHeightChanged() {
//     final newDistance = widget.mqttService.seatHeightNotifier.value;
//     setState(() {
//       distanceHistory.add(newDistance);
//       if (distanceHistory.length > 10) distanceHistory.removeAt(0);
//
//       timestampHistory.add(DateTime.now().toIso8601String().substring(11, 19));
//       if (timestampHistory.length > 10) timestampHistory.removeAt(0);
//     });
//   }
//
//   void _onCompressorFeedback() {
//     final feedbackValue =
//         widget.mqttService.suspensionCompressorNotifier.value;
//
//     if (!mounted) {
//       debugPrint("❌ [SUSPENSION] Widget not mounted, skipping update");
//       return;
//     }
//
//     if (!feedbackValue) {
//       debugPrint("🔴 [SUSPENSION] Feedback is FALSE - Turning compressor OFF");
//
//       // Update local state
//       setState(() {
//         compressorActive = false;
//       });
//
//       // CRITICAL: Notify parent IMMEDIATELY so it updates its state
//       widget.onCompressorStatusChanged(false);
//     } else {
//       debugPrint("⚠️ [SUSPENSION] Feedback is TRUE - No action needed");
//     }
//   }
//
//   void _onValveFeedback() {
//     final feedbackValue = widget.mqttService.suspensionValveNotifier.value;
//
//     if (!mounted) {
//       debugPrint("❌ [SUSPENSION] Widget not mounted, skipping update");
//       return;
//     }
//
//     if (!feedbackValue) {
//       debugPrint("🟡 [SUSPENSION] Feedback is FALSE - Turning valve OFF");
//
//       // Update local state
//       setState(() {
//         valveActive = false;
//       });
//
//       // CRITICAL: Notify parent IMMEDIATELY so it updates its state
//       widget.onValveStatusChanged(false);
//     } else {
//       debugPrint("⚠️ [SUSPENSION] Feedback is TRUE - No action needed");
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant SuspensionScreen oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.compressorActive != oldWidget.compressorActive) {
//       setState(() {
//         compressorActive = widget.compressorActive;
//       });
//       if (!_isInternalCompressorUpdate) {
//         _publishCompressor(compressorActive);
//       }
//     }
//
//     if (widget.valveActive != oldWidget.valveActive) {
//       setState(() {
//         valveActive = widget.valveActive;
//       });
//       if (!_isInternalValveUpdate) {
//         _publishValve(valveActive);
//       }
//     }
//
//     // Reset internal update flags after processing
//     _isInternalCompressorUpdate = false;
//     _isInternalValveUpdate = false;
//   }
//
//   void _updateConnectionStatus() {
//     if (!mounted) return;
//     setState(() {});
//   }
//
//   @override
//   void dispose() {
//     widget.mqttService.connectionStatusNotifier
//         .removeListener(_updateConnectionStatus);
//     widget.mqttService.seatHeightNotifier.removeListener(_onSeatHeightChanged);
//     widget.mqttService.suspensionCompressorNotifier
//         .removeListener(_onCompressorFeedback);
//     widget.mqttService.suspensionValveNotifier
//         .removeListener(_onValveFeedback);
//     _controller.dispose();
//     super.dispose();
//   }
//
//   Future<int?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     final int? userId = prefs.getInt('userId') ?? 0;
//     return userId;
//   }
//
//   Future<void> _publishCompressor(bool val) async {
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService
//           .publishMessage("seat/suspension/compressor1", message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/suspension/compressor1",
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   Future<void> _publishValve(bool val) async {
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService
//           .publishMessage("seat/suspension/valve1", message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/suspension/valve1",
//         "value": val ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   void _toggleCompressor(bool val) async {
//     _isInternalCompressorUpdate = true;
//     setState(() {
//       compressorActive = val;
//       if (compressorActive) {
//         valveActive = false;
//         // Publish OFF signals for valve
//         _publishValve(false);
//       }
//     });
//     widget.onCompressorStatusChanged(val);
//     await _publishCompressor(val);
//   }
//
//   void _toggleValve(bool val) async {
//     _isInternalValveUpdate = true;
//     setState(() {
//       valveActive = val;
//     });
//     widget.onValveStatusChanged(val);
//     await _publishValve(val);
//   }
//
//   void _updateCompressorLevel(double val) async {
//     widget.suspensionPercentNotifier.value = val;
//     if (widget.mqttService.connectionStatusNotifier.value) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": val.round(),
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService
//           .publishMessage("seat/suspension/compressor1/adjustment", message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/suspension/compressor1/adjustment",
//         "value": val.round(),
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
//     setState(() {
//       compressorHistory.add(val);
//       if (compressorHistory.length > 10) compressorHistory.removeAt(0);
//
//       timestampHistory.add(DateTime.now().toIso8601String().substring(11, 19));
//       if (timestampHistory.length > 10) timestampHistory.removeAt(0);
//
//       selectedDropdownValue = _nearestDropdownValue(val);
//     });
//   }
//
//   void _updateValveLevel(double val) async {
//     if (!widget.mqttService.connectionStatusNotifier.value) return;
//
//     setState(() => valveLevel = val);
//     final userId = await getUserId();
//     final message = jsonEncode({
//       "userId": userId,
//       "value": val.round(),
//       "timestamp": DateTime.now().toIso8601String(),
//     });
//     await widget.mqttService
//         .publishMessage("seat/suspension/valve1/adjustment", message);
//   }
//
//   Future<void> _onDropdownChanged(int? newValue) async {
//     if (newValue == null) return;
//
//     setState(() {
//       selectedDropdownValue = newValue;
//       widget.suspensionPercentNotifier.value = newValue.toDouble();
//
//       compressorHistory.add(newValue.toDouble());
//       if (compressorHistory.length > 10) compressorHistory.removeAt(0);
//
//       timestampHistory.add(DateTime.now().toIso8601String().substring(11, 19));
//       if (timestampHistory.length > 10) timestampHistory.removeAt(0);
//     });
//
//     if (widget.mqttConnected) {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": newValue,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService
//           .publishMessage("seat/suspension/compressor1/adjustment", message);
//     } else {
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "topic": "seat/suspension/compressor1/adjustment",
//         "value": newValue,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.bluetoothService.sendData(message);
//     }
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
//                   // Header Row
//                   Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "Suspension Control",
//                               style: TextStyle(
//                                   color: textColor,
//                                   fontSize: 20,
//                                   fontWeight: FontWeight.bold),
//                             ),
//                             Text(
//                               "SmartSeat - Adjust comfort level",
//                               style: TextStyle(
//                                   color: textColor.withOpacity(0.8),
//                                   fontSize: 13),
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
//                   // Distance Card with Animation
//                   _AnimatedDistanceCard(
//                     isDark: isDark,
//                     distanceNotifier: widget.distanceNotifier,
//                   ),
//
//                   const SizedBox(height: 6),
//
//                   // Section Label
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Control System',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//
//                   // Compressor Toggle Card with Animation
//                   _ToggleIconCard(
//                     label: 'Compressor Control',
//                     status: compressorActive ? 'Active' : 'Inactive',
//                     icon: Icons.compress,
//                     isEnabled: compressorActive,
//                     isDark: isDark,
//                     type: _ToggleType.compressor,
//                     onChanged: _toggleCompressor,
//                   ),
//                   const SizedBox(height: 12),
//
//                   // Valve Toggle Card with Animation
//                   _ToggleIconCard(
//                     label: 'Valve Control',
//                     status: valveActive ? 'Open' : 'Closed',
//                     icon: Icons.toggle_on_outlined,
//                     isEnabled: valveActive,
//                     isDark: isDark,
//                     type: _ToggleType.valve,
//                     onChanged: !compressorActive ? _toggleValve : null,
//                     isDisabled: compressorActive,
//                   ),
//                   const SizedBox(height: 24),
//
//                   // Section Label for Adjustment
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Level Adjustment',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//
//                   // Current Level Card with Animation
//                   _AnimatedLevelCard(
//                     isDark: isDark,
//                     level: widget.suspensionPercentNotifier.value,
//                     isActive: compressorActive,
//                   ),
//                   const SizedBox(height: 12),
//
//                   // Compressor Adjustment Slider Card (Styled like Lumbar)
//                   _AnimatedSliderCard(
//                     isDark: isDark,
//                     currentLevel: widget.suspensionPercentNotifier.value
//                         .clamp(0, 5)
//                         .toInt(),
//                     isActive: compressorActive,
//                     onChanged: _updateCompressorLevel,
//                   ),
//                   const SizedBox(height: 12),
//
//                   // Dropdown Adjustment Card with Animation
//                   _AnimatedDropdownCard(
//                     isDark: isDark,
//                     selectedValue: selectedDropdownValue,
//                     dropdownValues: dropdownValues,
//                     isActive: compressorActive,
//                     onChanged: _onDropdownChanged,
//                   ),
//                   const SizedBox(height: 24),
//
//                   // History Chart
//                   SuspensionHistoryChart(
//                     isDark: isDark,
//                     compressorData: compressorHistory,
//                     distanceData: distanceHistory,
//                     labels: timestampHistory,
//                   ),
//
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
// }
//
// // ============================================================================
// // ANIMATED DISTANCE CARD
// // ============================================================================
// class _AnimatedDistanceCard extends StatefulWidget {
//   final bool isDark;
//   final ValueNotifier<double> distanceNotifier;
//
//   const _AnimatedDistanceCard({
//     required this.isDark,
//     required this.distanceNotifier,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedDistanceCard> createState() => _AnimatedDistanceCardState();
// }
//
// class _AnimatedDistanceCardState extends State<_AnimatedDistanceCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _pulseController;
//
//   @override
//   void initState() {
//     super.initState();
//     _pulseController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     )..repeat(reverse: true);
//   }
//
//   @override
//   void dispose() {
//     _pulseController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//     final cardBg =
//     widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//
//     return ValueListenableBuilder<double>(
//       valueListenable: widget.distanceNotifier,
//       builder: (context, distance, _) {
//         return AnimatedBuilder(
//           animation: _pulseController,
//           builder: (context, child) {
//             final glowIntensity = _pulseController.value;
//
//             return AnimatedContainer(
//               duration: const Duration(milliseconds: 250),
//               decoration: BoxDecoration(
//                 color: cardBg,
//                 borderRadius: BorderRadius.circular(16),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.teal
//                         .withOpacity(0.1 + glowIntensity * 0.08),
//                     blurRadius: 12 + glowIntensity * 6,
//                     spreadRadius: 1 + glowIntensity * 2,
//                   ),
//                 ],
//                 border: Border.all(
//                   color: Colors.teal.withOpacity(0.2 + glowIntensity * 0.15),
//                   width: 1.5,
//                 ),
//               ),
//               padding:
//               const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
//               margin: const EdgeInsets.only(bottom: 18),
//               child: Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(7),
//                     decoration: BoxDecoration(
//                       color: Colors.teal.withOpacity(0.18),
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.teal
//                               .withOpacity(0.3 + glowIntensity * 0.2),
//                           blurRadius: 8 + glowIntensity * 4,
//                           spreadRadius: 1 + glowIntensity,
//                         ),
//                       ],
//                     ),
//                     child: Transform.scale(
//                       scale: 1.0 + glowIntensity * 0.05,
//                       child:
//                       const Icon(Icons.height, color: Colors.teal, size: 26),
//                     ),
//                   ),
//                   const SizedBox(width: 14),
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text('Current Distance',
//                           style:
//                           TextStyle(color: textColor.withOpacity(0.87))),
//                       const SizedBox(height: 4),
//                       Text('${distance.toStringAsFixed(1)} mm',
//                           style: TextStyle(
//                               color: textColor,
//                               fontSize: 24,
//                               fontWeight: FontWeight.w600)),
//                     ],
//                   ),
//                 ],
//               ),
//             );
//           },
//         );
//       },
//     );
//   }
// }
//
// // ============================================================================
// // ANIMATED LEVEL CARD
// // ============================================================================
// class _AnimatedLevelCard extends StatefulWidget {
//   final bool isDark;
//   final double level;
//   final bool isActive;
//
//   const _AnimatedLevelCard({
//     required this.isDark,
//     required this.level,
//     required this.isActive,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedLevelCard> createState() => _AnimatedLevelCardState();
// }
//
// class _AnimatedLevelCardState extends State<_AnimatedLevelCard>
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
//     if (widget.isActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedLevelCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isActive != oldWidget.isActive) {
//       if (widget.isActive) {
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
//         final glowIntensity = widget.isActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(16),
//             boxShadow: widget.isActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.isActive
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
//                   boxShadow: widget.isActive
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
//                   scale: 1.0 + (widget.isActive ? glowIntensity * 0.1 : 0),
//                   child: Icon(
//                     Icons.sync_alt,
//                     color: widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     size: 26,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text('Current Compressor Level',
//                         style: TextStyle(color: textColor.withOpacity(0.87))),
//                     const SizedBox(height: 4),
//                     Row(
//                       children: [
//                         Text(
//                           "Level ${widget.level.round()}",
//                           style: TextStyle(
//                               color: textColor,
//                               fontSize: 24,
//                               fontWeight: FontWeight.w600),
//                         ),
//                         if (widget.isActive) ...[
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
//
//               SizedBox(
//                 width: 50,
//                 height: 50,
//                 child: Stack(
//                   alignment: Alignment.center,
//                   children: [
//                     CircularProgressIndicator(
//                       value: widget.level.round() / 5,
//                       strokeWidth: 4,
//                       backgroundColor: Colors.blueGrey.withOpacity(0.2),
//                       valueColor: AlwaysStoppedAnimation<Color>(
//                         widget.isActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                       ),
//                     ),
//                     Text(
//                       '${widget.level.round()}',
//                       style: TextStyle(
//                         color: widget.isActive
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
// // ANIMATED SLIDER CARD (Like Lumbar Level Card)
// // ============================================================================
// class _AnimatedSliderCard extends StatefulWidget {
//   final bool isDark;
//   final int currentLevel;
//   final bool isActive;
//   final ValueChanged<double>? onChanged;
//
//   const _AnimatedSliderCard({
//     required this.isDark,
//     required this.currentLevel,
//     required this.isActive,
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
//     if (widget.isActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedSliderCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isActive != oldWidget.isActive) {
//       if (widget.isActive) {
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
//         final glowIntensity = widget.isActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(14),
//             boxShadow: widget.isActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.isActive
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
//               Row(
//                 children: [
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: Colors.blueGrey.withOpacity(0.16),
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: widget.isActive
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
//                       color:
//                       widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     'Compressor Level (0-5)',
//                     style: TextStyle(
//                       color: textColor,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 10),
//               Row(
//                 children: [
//                   Expanded(
//                     child: SliderTheme(
//                       data: SliderTheme.of(context).copyWith(
//                         activeTrackColor: widget.isActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         inactiveTrackColor: Colors.blueGrey.withOpacity(0.3),
//                         thumbColor: widget.isActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         overlayColor: Colors.blueAccent.withOpacity(0.2),
//                         trackHeight: 6,
//                       ),
//                       child: Slider(
//                         value: widget.currentLevel.toDouble().clamp(0, 5),
//                         min: 0,
//                         max: 5,
//                         divisions: 5,
//                         label: widget.currentLevel.toString(),
//                         onChanged: widget.isActive ? widget.onChanged : null,
//                       ),
//                     ),
//                   ),
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                     decoration: BoxDecoration(
//                       color: widget.isActive
//                           ? Colors.blueAccent.withOpacity(0.2)
//                           : Colors.blueGrey.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Text(
//                       widget.currentLevel.toString(),
//                       style: TextStyle(
//                         color: widget.isActive
//                             ? Colors.blueAccent
//                             : textColor.withOpacity(0.5),
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
//               // Level indicators
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: List.generate(6, (index) {
//                   final isSelected = index == widget.currentLevel;
//                   return AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     width: 40,
//                     height: 24,
//                     decoration: BoxDecoration(
//                       color: isSelected
//                           ? Colors.blueAccent.withOpacity(0.3)
//                           : Colors.transparent,
//                       borderRadius: BorderRadius.circular(6),
//                       border: Border.all(
//                         color: isSelected
//                             ? Colors.blueAccent
//                             : Colors.blueGrey.withOpacity(0.3),
//                         width: isSelected ? 1.5 : 1,
//                       ),
//                     ),
//                     child: Center(
//                       child: Text(
//                         '$index',
//                         style: TextStyle(
//                           color: isSelected
//                               ? Colors.blueAccent
//                               : textColor.withOpacity(0.5),
//                           fontWeight:
//                           isSelected ? FontWeight.bold : FontWeight.normal,
//                           fontSize: 12,
//                         ),
//                       ),
//                     ),
//                   );
//                 }),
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
// // ANIMATED DROPDOWN CARD
// // ============================================================================
// class _AnimatedDropdownCard extends StatefulWidget {
//   final bool isDark;
//   final int selectedValue;
//   final List<int> dropdownValues;
//   final bool isActive;
//   final ValueChanged<int?>? onChanged;
//
//   const _AnimatedDropdownCard({
//     required this.isDark,
//     required this.selectedValue,
//     required this.dropdownValues,
//     required this.isActive,
//     this.onChanged,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedDropdownCard> createState() => _AnimatedDropdownCardState();
// }
//
// class _AnimatedDropdownCardState extends State<_AnimatedDropdownCard>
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
//     if (widget.isActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedDropdownCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isActive != oldWidget.isActive) {
//       if (widget.isActive) {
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
//         final glowIntensity = widget.isActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(14),
//             boxShadow: widget.isActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.isActive
//                 ? Border.all(
//               color: Colors.blueAccent
//                   .withOpacity(0.3 + glowIntensity * 0.2),
//               width: 1.5,
//             )
//                 : null,
//           ),
//           padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: Colors.blueGrey.withOpacity(0.16),
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: widget.isActive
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
//                       Icons.list_alt,
//                       size: 20,
//                       color:
//                       widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     "Quick Level Select",
//                     style: TextStyle(
//                         color: textColor.withOpacity(0.85),
//                         fontWeight: FontWeight.bold),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 16),
//               Container(
//                 padding:
//                 const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: widget.isActive
//                       ? Colors.blueAccent.withOpacity(0.1)
//                       : Colors.blueGrey.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(
//                     color: widget.isActive
//                         ? Colors.blueAccent.withOpacity(0.3)
//                         : Colors.blueGrey.withOpacity(0.2),
//                   ),
//                 ),
//                 child: DropdownButtonHideUnderline(
//                   child: DropdownButton<int>(
//                     value: widget.selectedValue,
//                     items: widget.dropdownValues
//                         .map((val) => DropdownMenuItem(
//                       value: val,
//                       child: Row(
//                         children: [
//                           Container(
//                             width: 24,
//                             height: 24,
//                             decoration: BoxDecoration(
//                               color: val == widget.selectedValue
//                                   ? Colors.blueAccent.withOpacity(0.2)
//                                   : Colors.transparent,
//                               borderRadius: BorderRadius.circular(6),
//                             ),
//                             child: Center(
//                               child: Text(
//                                 '$val',
//                                 style: TextStyle(
//                                   color: val == widget.selectedValue
//                                       ? Colors.blueAccent
//                                       : textColor,
//                                   fontWeight: val == widget.selectedValue
//                                       ? FontWeight.bold
//                                       : FontWeight.normal,
//                                 ),
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: 10),
//                           Text("Level $val",
//                               style: TextStyle(color: textColor)),
//                         ],
//                       ),
//                     ))
//                         .toList(),
//                     onChanged: widget.isActive ? widget.onChanged : null,
//                     dropdownColor: cardBg,
//                     isExpanded: true,
//                     icon: Icon(
//                       Icons.keyboard_arrow_down,
//                       color:
//                       widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     ),
//                   ),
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
//                       // Show disabled hint when compressor is active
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
//
//




import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_seat_solutions/Services/seatDataService.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
import 'package:smart_seat_solutions/sharedFiles/suspension_history_chart.dart';

// Toggle type enum for different animations
enum _ToggleType {
  compressor,
  valve
}

class SuspensionScreen extends StatefulWidget {
  final bool isDark;
  final double initialCompressorLevel;
  final double initialValveLevel;
  final bool mqttConnected;
  final MQTTService mqttService;
  final ValueNotifier<double> suspensionPercentNotifier;
  final ValueNotifier<double> distanceNotifier;

  final bool compressorActive;
  final bool valveActive;

  final ValueChanged<bool> onCompressorStatusChanged;
  final ValueChanged<bool> onValveStatusChanged;
  final BLEService bluetoothService;

  const SuspensionScreen({
    Key? key,
    required this.isDark,
    this.initialCompressorLevel = 50,
    this.initialValveLevel = 0,
    required this.mqttConnected,
    required this.mqttService,
    required this.suspensionPercentNotifier,
    required this.distanceNotifier,
    required this.compressorActive,
    required this.valveActive,
    required this.onCompressorStatusChanged,
    required this.onValveStatusChanged,
    required this.bluetoothService,
  }) : super(key: key);

  @override
  State<SuspensionScreen> createState() => _SuspensionScreenState();
}

class _SuspensionScreenState extends State<SuspensionScreen>
    with SingleTickerProviderStateMixin {
  late bool compressorActive;
  late double valveLevel;
  late bool valveActive;

  late AnimationController _controller;
  late Animation<double> _seatHeightAnimation;

  List<double> compressorHistory = [];
  List<double> distanceHistory = [];
  List<String> timestampHistory = [];

  // Dropdown values 0 to 5 by step 1
  // final List<int> dropdownValues = List.generate(6, (index) => index);
  final List<int> dropdownValues = List.generate(7, (index) => 60 + index * 20);
  late int selectedDropdownValue;

  // Internal flags to prevent duplicate publishing on programmatic changes
  bool _isInternalCompressorUpdate = false;
  bool _isInternalValveUpdate = false;
  final _seat = SeatDataService.instance;
  @override
  void initState() {
    super.initState();

    // Clamp initial compressor value within slider range (0 to 5)
    final currentVal = widget.suspensionPercentNotifier.value;
    if (currentVal < 0 || currentVal > 5) {
      widget.suspensionPercentNotifier.value = 0;
    }

    valveLevel = widget.initialValveLevel;
    compressorActive = widget.compressorActive;
    valveActive = widget.valveActive;

    // Initialize dropdown selection with current compressor level clamped to nearest dropdown value
    selectedDropdownValue =
        _nearestDropdownValue(widget.suspensionPercentNotifier.value);

    compressorHistory = List<double>.generate(
        10, (_) => widget.suspensionPercentNotifier.value)
        .toList();
    distanceHistory = List<double>.generate(
        10, (_) => _seat.seatHeightNotifier.value)
        .toList();
    timestampHistory = List<String>.generate(
      10,
          (_) => DateTime.now().toIso8601String().substring(11, 19),
    );

    widget.mqttService.connectionStatusNotifier
        .addListener(_updateConnectionStatus);
    _seat.seatHeightNotifier.addListener(_onSeatHeightChanged);

    _seat.suspensionCompressorNotifier
        .addListener(_onCompressorFeedback);
    _seat.suspensionValveNotifier.addListener(_onValveFeedback);

    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _seatHeightAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  int _nearestDropdownValue(double value) {
    int nearest = dropdownValues.first;
    int smallestDiff = (value - nearest).abs().toInt();
    for (int val in dropdownValues) {
      int diff = (value - val).abs().toInt();
      if (diff < smallestDiff) {
        nearest = val;
        smallestDiff = diff;
      }
    }
    return nearest;
  }

  void _onSeatHeightChanged() {
    final newDistance = _seat.seatHeightNotifier.value;
    setState(() {
      distanceHistory.add(newDistance);
      if (distanceHistory.length > 10) distanceHistory.removeAt(0);

      timestampHistory.add(DateTime.now().toIso8601String().substring(11, 19));
      if (timestampHistory.length > 10) timestampHistory.removeAt(0);
    });
  }

  void _onCompressorFeedback() {
    final feedbackValue =
        _seat.suspensionCompressorNotifier.value;

    if (!mounted) {
      debugPrint("❌ [SUSPENSION] Widget not mounted, skipping update");
      return;
    }

    if (!feedbackValue) {
      debugPrint("🔴 [SUSPENSION] Feedback is FALSE - Turning compressor OFF");

      // Update local state
      setState(() {
        compressorActive = false;
      });

      // CRITICAL: Notify parent IMMEDIATELY so it updates its state
      widget.onCompressorStatusChanged(false);
    } else {
      debugPrint("⚠️ [SUSPENSION] Feedback is TRUE - No action needed");
    }
  }

  void _onValveFeedback() {
    final feedbackValue = _seat.suspensionValveNotifier.value;

    if (!mounted) {
      debugPrint("❌ [SUSPENSION] Widget not mounted, skipping update");
      return;
    }

    if (!feedbackValue) {
      debugPrint("🟡 [SUSPENSION] Feedback is FALSE - Turning valve OFF");

      // Update local state
      setState(() {
        valveActive = false;
      });

      // CRITICAL: Notify parent IMMEDIATELY so it updates its state
      widget.onValveStatusChanged(false);
    } else {
      debugPrint("⚠️ [SUSPENSION] Feedback is TRUE - No action needed");
    }
  }

  @override
  void didUpdateWidget(covariant SuspensionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.compressorActive != oldWidget.compressorActive) {
      setState(() {
        compressorActive = widget.compressorActive;
      });
      if (!_isInternalCompressorUpdate) {
        _publishCompressor(compressorActive);
      }
    }

    if (widget.valveActive != oldWidget.valveActive) {
      setState(() {
        valveActive = widget.valveActive;
      });
      if (!_isInternalValveUpdate) {
        _publishValve(valveActive);
      }
    }

    // Reset internal update flags after processing
    _isInternalCompressorUpdate = false;
    _isInternalValveUpdate = false;
  }

  void _updateConnectionStatus() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    widget.mqttService.connectionStatusNotifier
        .removeListener(_updateConnectionStatus);
    _seat.seatHeightNotifier.removeListener(_onSeatHeightChanged);
    _seat.suspensionCompressorNotifier
        .removeListener(_onCompressorFeedback);
    _seat.suspensionValveNotifier
        .removeListener(_onValveFeedback);
    _controller.dispose();
    super.dispose();
  }

  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId') ?? 0;
    return userId;
  }

  Future<void> _publishCompressor(bool val) async {
    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService
          .publishMessage("seat/suspension/compressor1", message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/suspension/compressor1",
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
  }

  Future<void> _publishValve(bool val) async {
    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService
          .publishMessage("seat/suspension/valve1", message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/suspension/valve1",
        "value": val ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
  }

  void _toggleCompressor(bool val) async {
    _isInternalCompressorUpdate = true;
    setState(() {
      compressorActive = val;
      if (compressorActive) {
        valveActive = false;
        // Publish OFF signals for valve
        _publishValve(false);
      }
    });
    widget.onCompressorStatusChanged(val);
    await _publishCompressor(val);
  }

  void _toggleValve(bool val) async {
    _isInternalValveUpdate = true;
    setState(() {
      valveActive = val;
    });
    widget.onValveStatusChanged(val);
    await _publishValve(val);
  }

  void _updateCompressorLevel(double val) async {
    widget.suspensionPercentNotifier.value = val;
    if (widget.mqttService.connectionStatusNotifier.value) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": val.round(),
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService
          .publishMessage("seat/suspension/compressor1/adjustment", message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/suspension/compressor1/adjustment",
        "value": val.round(),
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
    setState(() {
      compressorHistory.add(val);
      if (compressorHistory.length > 10) compressorHistory.removeAt(0);

      timestampHistory.add(DateTime.now().toIso8601String().substring(11, 19));
      if (timestampHistory.length > 10) timestampHistory.removeAt(0);

      selectedDropdownValue = _nearestDropdownValue(val);
    });
  }

  void _updateValveLevel(double val) async {
    if (!widget.mqttService.connectionStatusNotifier.value) return;

    setState(() => valveLevel = val);
    final userId = await getUserId();
    final message = jsonEncode({
      "userId": userId,
      "value": val.round(),
      "timestamp": DateTime.now().toIso8601String(),
    });
    await widget.mqttService
        .publishMessage("seat/suspension/valve1/adjustment", message);
  }

  Future<void> _onDropdownChanged(int? newValue) async {
    if (newValue == null) return;

    setState(() {
      selectedDropdownValue = newValue;
      widget.suspensionPercentNotifier.value = newValue.toDouble();

      compressorHistory.add(newValue.toDouble());
      if (compressorHistory.length > 10) compressorHistory.removeAt(0);

      timestampHistory.add(DateTime.now().toIso8601String().substring(11, 19));
      if (timestampHistory.length > 10) timestampHistory.removeAt(0);
    });

    if (widget.mqttConnected) {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": newValue,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService
          .publishMessage("seat/suspension/compressor1/adjustment", message);
    } else {
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "topic": "seat/suspension/compressor1/adjustment",
        "value": newValue,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.bluetoothService.sendData(message);
    }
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
                  // Header Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Suspension Control",
                              style: TextStyle(
                                  color: textColor,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              "SmartSeat - Adjust comfort level",
                              style: TextStyle(
                                  color: textColor.withOpacity(0.8),
                                  fontSize: 13),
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

                  // Distance Card with Animation
                  _AnimatedDistanceCard(
                    isDark: isDark,
                    distanceNotifier: widget.distanceNotifier,
                  ),

                  const SizedBox(height: 6),

                  // Section Label
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                      'Control System',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Compressor Toggle Card with Animation
                  _ToggleIconCard(
                    label: 'Compressor Control',
                    status: compressorActive ? 'Active' : 'Inactive',
                    icon: Icons.compress,
                    isEnabled: compressorActive,
                    isDark: isDark,
                    type: _ToggleType.compressor,
                    onChanged: _toggleCompressor,
                  ),
                  const SizedBox(height: 12),

                  // Valve Toggle Card with Animation
                  _ToggleIconCard(
                    label: 'Valve Control',
                    status: valveActive ? 'Open' : 'Closed',
                    icon: Icons.toggle_on_outlined,
                    isEnabled: valveActive,
                    isDark: isDark,
                    type: _ToggleType.valve,
                    onChanged: !compressorActive ? _toggleValve : null,
                    isDisabled: compressorActive,
                  ),
                  const SizedBox(height: 24),

                  // Section Label for Adjustment
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                      'Level Adjustment',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Current Level Card with Animation
                  _AnimatedLevelCard(
                    isDark: isDark,
                    level: widget.suspensionPercentNotifier.value,
                    isActive: compressorActive,
                  ),
                  const SizedBox(height: 12),

                  // Compressor Adjustment Slider Card (Styled like Lumbar)
                  _AnimatedSliderCard(
                    isDark: isDark,
                    currentLevel: widget.suspensionPercentNotifier.value
                        .clamp(60,180)
                        .toInt(),
                    isActive: compressorActive,
                    onChanged: _updateCompressorLevel,
                  ),
                  const SizedBox(height: 12),

                  // Dropdown Adjustment Card with Animation
                  _AnimatedDropdownCard(
                    isDark: isDark,
                    selectedValue: selectedDropdownValue,
                    dropdownValues: dropdownValues,
                    isActive: compressorActive,
                    onChanged: _onDropdownChanged,
                  ),
                  const SizedBox(height: 24),

                  // History Chart
                  SuspensionHistoryChart(
                    isDark: isDark,
                    compressorData: compressorHistory,
                    distanceData: distanceHistory,
                    labels: timestampHistory,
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
}

// ============================================================================
// ANIMATED DISTANCE CARD
// ============================================================================
class _AnimatedDistanceCard extends StatefulWidget {
  final bool isDark;
  final ValueNotifier<double> distanceNotifier;

  const _AnimatedDistanceCard({
    required this.isDark,
    required this.distanceNotifier,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedDistanceCard> createState() => _AnimatedDistanceCardState();
}

class _AnimatedDistanceCardState extends State<_AnimatedDistanceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final cardBg =
    widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;

    return ValueListenableBuilder<double>(
      valueListenable: widget.distanceNotifier,
      builder: (context, distance, _) {
        return AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final glowIntensity = _pulseController.value;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.teal
                        .withOpacity(0.1 + glowIntensity * 0.08),
                    blurRadius: 12 + glowIntensity * 6,
                    spreadRadius: 1 + glowIntensity * 2,
                  ),
                ],
                border: Border.all(
                  color: Colors.teal.withOpacity(0.2 + glowIntensity * 0.15),
                  width: 1.5,
                ),
              ),
              padding:
              const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              margin: const EdgeInsets.only(bottom: 18),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.teal.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.teal
                              .withOpacity(0.3 + glowIntensity * 0.2),
                          blurRadius: 8 + glowIntensity * 4,
                          spreadRadius: 1 + glowIntensity,
                        ),
                      ],
                    ),
                    child: Transform.scale(
                      scale: 1.0 + glowIntensity * 0.05,
                      child:
                      const Icon(Icons.height, color: Colors.teal, size: 26),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current Distance',
                          style:
                          TextStyle(color: textColor.withOpacity(0.87))),
                      const SizedBox(height: 4),
                      Text('${distance.toStringAsFixed(1)} mm',
                          style: TextStyle(
                              color: textColor,
                              fontSize: 24,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED LEVEL CARD
// ============================================================================
class _AnimatedLevelCard extends StatefulWidget {
  final bool isDark;
  final double level;
  final bool isActive;

  const _AnimatedLevelCard({
    required this.isDark,
    required this.level,
    required this.isActive,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedLevelCard> createState() => _AnimatedLevelCardState();
}

class _AnimatedLevelCardState extends State<_AnimatedLevelCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.isActive) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedLevelCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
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
        final glowIntensity = widget.isActive ? _glowController.value : 0.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.isActive
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.15 + glowIntensity * 0.1),
                blurRadius: 12 + glowIntensity * 8,
                spreadRadius: 1 + glowIntensity * 2,
              ),
            ]
                : [],
            border: widget.isActive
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
                  boxShadow: widget.isActive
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
                  scale: 1.0 + (widget.isActive ? glowIntensity * 0.1 : 0),
                  child: Icon(
                    Icons.sync_alt,
                    color: widget.isActive ? Colors.blueAccent : Colors.blueGrey,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Compressor Level',
                        style: TextStyle(color: textColor.withOpacity(0.87))),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          "Level ${widget.level.round()}",
                          style: TextStyle(
                              color: textColor,
                              fontSize: 24,
                              fontWeight: FontWeight.w600),
                        ),
                        if (widget.isActive) ...[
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

              SizedBox(
                width: 50,
                height: 50,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: widget.level.round() / 5,
                      strokeWidth: 4,
                      backgroundColor: Colors.blueGrey.withOpacity(0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.isActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                      ),
                    ),
                    Text(
                      '${widget.level.round()}',
                      style: TextStyle(
                        color: widget.isActive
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
// ANIMATED SLIDER CARD
// ============================================================================
// class _AnimatedSliderCard extends StatefulWidget {
//   final bool isDark;
//   final int currentLevel;
//   final bool isActive;
//   final ValueChanged<double>? onChanged;
//
//   const _AnimatedSliderCard({
//     required this.isDark,
//     required this.currentLevel,
//     required this.isActive,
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
//     if (widget.isActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedSliderCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isActive != oldWidget.isActive) {
//       if (widget.isActive) {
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
//         final glowIntensity = widget.isActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(14),
//             boxShadow: widget.isActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.isActive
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
//               Row(
//                 children: [
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: Colors.blueGrey.withOpacity(0.16),
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: widget.isActive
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
//                       color:
//                       widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     'Compressor Level (0-5)',
//                     style: TextStyle(
//                       color: textColor,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 10),
//               Row(
//                 children: [
//                   Expanded(
//                     child: SliderTheme(
//                       data: SliderTheme.of(context).copyWith(
//                         activeTrackColor: widget.isActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         inactiveTrackColor: Colors.blueGrey.withOpacity(0.3),
//                         thumbColor: widget.isActive
//                             ? Colors.blueAccent
//                             : Colors.blueGrey,
//                         overlayColor: Colors.blueAccent.withOpacity(0.2),
//                         trackHeight: 6,
//                       ),
//                       child: Slider(
//                         value: widget.currentLevel.toDouble().clamp(0, 5),
//                         min: 0,
//                         max: 5,
//                         divisions: 5,
//                         label: widget.currentLevel.toString(),
//                         onChanged: widget.isActive ? widget.onChanged : null,
//                       ),
//                     ),
//                   ),
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                     decoration: BoxDecoration(
//                       color: widget.isActive
//                           ? Colors.blueAccent.withOpacity(0.2)
//                           : Colors.blueGrey.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Text(
//                       widget.currentLevel.toString(),
//                       style: TextStyle(
//                         color: widget.isActive
//                             ? Colors.blueAccent
//                             : textColor.withOpacity(0.5),
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
//               // Level indicators
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: List.generate(6, (index) {
//                   final isSelected = index == widget.currentLevel;
//                   return AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     width: 40,
//                     height: 24,
//                     decoration: BoxDecoration(
//                       color: isSelected
//                           ? Colors.blueAccent.withOpacity(0.3)
//                           : Colors.transparent,
//                       borderRadius: BorderRadius.circular(6),
//                       border: Border.all(
//                         color: isSelected
//                             ? Colors.blueAccent
//                             : Colors.blueGrey.withOpacity(0.3),
//                         width: isSelected ? 1.5 : 1,
//                       ),
//                     ),
//                     child: Center(
//                       child: Text(
//                         '$index',
//                         style: TextStyle(
//                           color: isSelected
//                               ? Colors.blueAccent
//                               : textColor.withOpacity(0.5),
//                           fontWeight:
//                           isSelected ? FontWeight.bold : FontWeight.normal,
//                           fontSize: 12,
//                         ),
//                       ),
//                     ),
//                   );
//                 }),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }


class _AnimatedSliderCard extends StatefulWidget {
  final bool isDark;
  final int currentLevel; // mm value: 60, 80, 100, 120, 140, 160, 180
  final bool isActive;
  final ValueChanged<double>? onChanged;

  const _AnimatedSliderCard({
    required this.isDark,
    required this.currentLevel,
    required this.isActive,
    this.onChanged,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedSliderCard> createState() => _AnimatedSliderCardState();
}

class _AnimatedSliderCardState extends State<_AnimatedSliderCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  static const List<int> _mmValues = [60, 80, 100, 120, 140, 160, 180];

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.isActive) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedSliderCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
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

    // Use actual mm values directly on slider (60 to 180)
    final double sliderValue =
    widget.currentLevel.toDouble().clamp(60.0, 180.0);

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final glowIntensity = widget.isActive ? _glowController.value : 0.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: widget.isActive
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.15 + glowIntensity * 0.1),
                blurRadius: 12 + glowIntensity * 8,
                spreadRadius: 1 + glowIntensity * 2,
              ),
            ]
                : [],
            border: widget.isActive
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
              // ── Header Row ──────────────────────────────────────
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: widget.isActive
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
                      color: widget.isActive
                          ? Colors.blueAccent
                          : Colors.blueGrey,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Compressor Level (60–180 mm)',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // ── Slider Row ──────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: widget.isActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                        inactiveTrackColor:
                        Colors.blueGrey.withOpacity(0.3),
                        thumbColor: widget.isActive
                            ? Colors.blueAccent
                            : Colors.blueGrey,
                        overlayColor:
                        Colors.blueAccent.withOpacity(0.2),
                        trackHeight: 6,
                      ),
                      child: Slider(
                        value: sliderValue,
                        min: 60,
                        max: 180,
                        divisions: 6, // (180 - 60) / 20 = 6 steps
                        label: '${sliderValue.round()} mm',
                        onChanged: widget.isActive
                            ? (newValue) {
                          // Snap to nearest 20 mm step
                          final snapped =
                              ((newValue - 60) / 20).round() * 20 + 60;
                          widget.onChanged
                              ?.call(snapped.toDouble());
                        }
                            : null,
                      ),
                    ),
                  ),

                  // ── Current value badge ──────────────────────────
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.isActive
                          ? Colors.blueAccent.withOpacity(0.2)
                          : Colors.blueGrey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${sliderValue.round()}\nmm',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: widget.isActive
                            ? Colors.blueAccent
                            : textColor.withOpacity(0.5),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // ── Level indicators (60 – 180 mm) ──────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_mmValues.length, (index) {
                  final mmVal = _mmValues[index];
                  final isSelected = mmVal == sliderValue.round();

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 40,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.blueAccent.withOpacity(0.3)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isSelected
                            ? Colors.blueAccent
                            : Colors.blueGrey.withOpacity(0.3),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$mmVal',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.blueAccent
                              : textColor.withOpacity(0.5),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  );
                }),
              ),

              // ── Sub-label row ──────────────────────────────────
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_mmValues.length, (index) {
                  final mmVal = _mmValues[index];
                  final isSelected = mmVal == sliderValue.round();
                  return SizedBox(
                    width: 40,
                    child: Center(
                      child: Text(
                        'mm',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.blueAccent.withOpacity(0.8)
                              : textColor.withOpacity(0.3),
                          fontSize: 8,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED DROPDOWN CARD
// ============================================================================
// class _AnimatedDropdownCard extends StatefulWidget {
//   final bool isDark;
//   final int selectedValue;
//   final List<int> dropdownValues;
//   final bool isActive;
//   final ValueChanged<int?>? onChanged;
//
//   const _AnimatedDropdownCard({
//     required this.isDark,
//     required this.selectedValue,
//     required this.dropdownValues,
//     required this.isActive,
//     this.onChanged,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedDropdownCard> createState() => _AnimatedDropdownCardState();
// }
//
// class _AnimatedDropdownCardState extends State<_AnimatedDropdownCard>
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
//     if (widget.isActive) {
//       _glowController.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedDropdownCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isActive != oldWidget.isActive) {
//       if (widget.isActive) {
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
//         final glowIntensity = widget.isActive ? _glowController.value : 0.0;
//
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(14),
//             boxShadow: widget.isActive
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 + glowIntensity * 0.1),
//                 blurRadius: 12 + glowIntensity * 8,
//                 spreadRadius: 1 + glowIntensity * 2,
//               ),
//             ]
//                 : [],
//             border: widget.isActive
//                 ? Border.all(
//               color: Colors.blueAccent
//                   .withOpacity(0.3 + glowIntensity * 0.2),
//               width: 1.5,
//             )
//                 : null,
//           ),
//           padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   AnimatedContainer(
//                     duration: const Duration(milliseconds: 200),
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: Colors.blueGrey.withOpacity(0.16),
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: widget.isActive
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
//                       Icons.list_alt,
//                       size: 20,
//                       color:
//                       widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     "Quick Level Select",
//                     style: TextStyle(
//                         color: textColor.withOpacity(0.85),
//                         fontWeight: FontWeight.bold),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 16),
//               Container(
//                 padding:
//                 const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: widget.isActive
//                       ? Colors.blueAccent.withOpacity(0.1)
//                       : Colors.blueGrey.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(
//                     color: widget.isActive
//                         ? Colors.blueAccent.withOpacity(0.3)
//                         : Colors.blueGrey.withOpacity(0.2),
//                   ),
//                 ),
//                 child: DropdownButtonHideUnderline(
//                   child: DropdownButton<int>(
//                     value: widget.selectedValue,
//                     items: widget.dropdownValues
//                         .map((val) => DropdownMenuItem(
//                       value: val,
//                       child: Row(
//                         children: [
//                           Container(
//                             width: 24,
//                             height: 24,
//                             decoration: BoxDecoration(
//                               color: val == widget.selectedValue
//                                   ? Colors.blueAccent.withOpacity(0.2)
//                                   : Colors.transparent,
//                               borderRadius: BorderRadius.circular(6),
//                             ),
//                             child: Center(
//                               child: Text(
//                                 '$val',
//                                 style: TextStyle(
//                                   color: val == widget.selectedValue
//                                       ? Colors.blueAccent
//                                       : textColor,
//                                   fontWeight: val == widget.selectedValue
//                                       ? FontWeight.bold
//                                       : FontWeight.normal,
//                                 ),
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: 10),
//                           Text("Level $val",
//                               style: TextStyle(color: textColor)),
//                         ],
//                       ),
//                     ))
//                         .toList(),
//                     onChanged: widget.isActive ? widget.onChanged : null,
//                     dropdownColor: cardBg,
//                     isExpanded: true,
//                     icon: Icon(
//                       Icons.keyboard_arrow_down,
//                       color:
//                       widget.isActive ? Colors.blueAccent : Colors.blueGrey,
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

class _AnimatedDropdownCard extends StatefulWidget {
  final bool isDark;
  final int selectedValue; // mm value: 60, 80, 100, 120, 140, 160, 180
  final List<int> dropdownValues; // [60, 80, 100, 120, 140, 160, 180]
  final bool isActive;
  final ValueChanged<int?>? onChanged;

  const _AnimatedDropdownCard({
    required this.isDark,
    required this.selectedValue,
    required this.dropdownValues,
    required this.isActive,
    this.onChanged,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedDropdownCard> createState() => _AnimatedDropdownCardState();
}

class _AnimatedDropdownCardState extends State<_AnimatedDropdownCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.isActive) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedDropdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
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

    // Safety check — ensure selectedValue exists in dropdown list
    final safeSelectedValue =
    widget.dropdownValues.contains(widget.selectedValue)
        ? widget.selectedValue
        : widget.dropdownValues.first;

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final glowIntensity = widget.isActive ? _glowController.value : 0.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            boxShadow: widget.isActive
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.15 + glowIntensity * 0.1),
                blurRadius: 12 + glowIntensity * 8,
                spreadRadius: 1 + glowIntensity * 2,
              ),
            ]
                : [],
            border: widget.isActive
                ? Border.all(
              color: Colors.blueAccent
                  .withOpacity(0.3 + glowIntensity * 0.2),
              width: 1.5,
            )
                : null,
          ),
          padding:
          const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: widget.isActive
                          ? [
                        BoxShadow(
                          color: Colors.blueAccent.withOpacity(
                              0.3 + glowIntensity * 0.3),
                          blurRadius: 8 + glowIntensity * 6,
                          spreadRadius: 1 + glowIntensity * 2,
                        ),
                      ]
                          : [],
                    ),
                    child: Icon(
                      Icons.list_alt,
                      size: 20,
                      color: widget.isActive
                          ? Colors.blueAccent
                          : Colors.blueGrey,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "Quick Level Select (60–180 mm)",
                    style: TextStyle(
                      color: textColor.withOpacity(0.85),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.isActive
                      ? Colors.blueAccent.withOpacity(0.1)
                      : Colors.blueGrey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: widget.isActive
                        ? Colors.blueAccent.withOpacity(0.3)
                        : Colors.blueGrey.withOpacity(0.2),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: safeSelectedValue,
                    items: widget.dropdownValues
                        .map(
                          (val) => DropdownMenuItem<int>(
                        value: val,
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 28,
                              decoration: BoxDecoration(
                                color: val == safeSelectedValue
                                    ? Colors.blueAccent
                                    .withOpacity(0.2)
                                    : Colors.transparent,
                                borderRadius:
                                BorderRadius.circular(6),
                              ),
                              child: Center(
                                child: Text(
                                  '$val',
                                  style: TextStyle(
                                    color:
                                    val == safeSelectedValue
                                        ? Colors.blueAccent
                                        : textColor,
                                    fontWeight:
                                    val == safeSelectedValue
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "$val mm",
                              style:
                              TextStyle(color: textColor),
                            ),
                          ],
                        ),
                      ),
                    )
                        .toList(),
                    onChanged:
                    widget.isActive ? widget.onChanged : null,
                    dropdownColor: cardBg,
                    isExpanded: true,
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      color: widget.isActive
                          ? Colors.blueAccent
                          : Colors.blueGrey,
                    ),
                  ),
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
                      // Show disabled hint when compressor is active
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