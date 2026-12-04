







// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
// import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
//
//
// class ClimateScreen extends StatefulWidget {
//   final bool isDark;
//   final double cabinTemp;
//   final int targetTemp;
//   final bool heaterFront;
//   final bool heaterRear;
//   final bool fanOn;
//   final bool mqttConnected;
//   final MQTTService mqttService;
//   final BLEService bluetoothService;
//
//   // Callbacks for relay updates from voice assistant or toggles
//   final Function(bool) onHeater1Toggle;
//   final Function(bool) onHeater2Toggle;
//   final Function(bool) onFanToggle;
//
//   const ClimateScreen({
//     Key? key,
//     required this.isDark,
//     required this.cabinTemp,
//     required this.targetTemp,
//     required this.heaterFront,
//     required this.heaterRear,
//     required this.fanOn,
//     required this.mqttConnected,
//     required this.mqttService,
//     required this.bluetoothService,
//     required this.onHeater1Toggle,
//     required this.onHeater2Toggle,
//     required this.onFanToggle,
//   }) : super(key: key);
//
//   @override
//   State<ClimateScreen> createState() => _ClimateScreenState();
// }
//
// class _ClimateScreenState extends State<ClimateScreen> {
//   late double cabinTemp;
//   late int targetTemp;
//
//   // Internal flags to prevent duplicate MQTT publish during programmatic updates
//   bool _isInternalHeater1Update = false;
//   bool _isInternalHeater2Update = false;
//   bool _isInternalFanUpdate = false;
//
//   // Local states to mirror toggles for UI control
//   late bool heaterFront;
//   late bool heaterRear;
//   late bool fanOn;
//
//   @override
//   void initState() {
//     super.initState();
//     cabinTemp = widget.cabinTemp;
//     targetTemp = widget.targetTemp;
//
//     heaterFront = widget.heaterFront;
//     heaterRear = widget.heaterRear;
//     fanOn = widget.fanOn;
//   }
//
//   @override
//   void didUpdateWidget(ClimateScreen oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.heaterFront != oldWidget.heaterFront) {
//       setState(() {
//         heaterFront = widget.heaterFront;
//       });
//       if (!_isInternalHeater1Update) {
//         _publishControl('seat/heater1', heaterFront);
//       }
//     }
//
//     if (widget.heaterRear != oldWidget.heaterRear) {
//       setState(() {
//         heaterRear = widget.heaterRear;
//       });
//       if (!_isInternalHeater2Update) {
//         _publishControl('seat/heater2', heaterRear);
//       }
//     }
//
//     if (widget.fanOn != oldWidget.fanOn) {
//       setState(() {
//         fanOn = widget.fanOn;
//       });
//       if (!_isInternalFanUpdate) {
//         _publishControl('seat/fan', fanOn);
//       }
//     }
//
//     // Reset all internal flags after processing
//     _isInternalHeater1Update = false;
//     _isInternalHeater2Update = false;
//     _isInternalFanUpdate = false;
//   }
//
//   Future<int?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     final int? userId = prefs.getInt('userId') ?? 0;
//     return userId;
//   }
//
//   // Modified: Added BLE fallback when MQTT is disconnected
//   Future<void> _publishControl(String topic, bool value) async {
//     if (widget.mqttConnected) {
//       // Existing MQTT logic - DO NOT CHANGE
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": value ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService.publishMessage(topic, message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message;
//
//       switch (topic) {
//         case 'seat/heater1':
//
//           // command = value ? '1' : '0';
//            message = jsonEncode({
//             "userId": userId,
//              "topic" : topic,
//             "value": value ? 1 : 0,
//             "timestamp": DateTime.now().toIso8601String(),
//           });
//           break;
//         case 'seat/heater2':
//           // command = value ? '1' : '0';
//
//           message = jsonEncode({
//             "userId": userId,
//             "topic" : topic,
//             "value": value ? 1 : 0,
//             "timestamp": DateTime.now().toIso8601String(),
//           });
//           break;
//         case 'seat/fan':
//           // command = value ? '1' : '0';
//
//           message = jsonEncode({
//             "userId": userId,
//             "topic" : topic,
//             "value": value ? 1 : 0,
//             "timestamp": DateTime.now().toIso8601String(),
//           });
//           break;
//         default:
//           return;
//       }
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   void _updateHeater1(bool value) {
//     _isInternalHeater1Update = true;
//     setState(() {
//       heaterFront = value;
//     });
//     widget.onHeater1Toggle(value);
//     _publishControl('seat/heater1', value);
//   }
//
//   void _updateHeater2(bool value) {
//     _isInternalHeater2Update = true;
//     setState(() {
//       heaterRear = value;
//     });
//     widget.onHeater2Toggle(value);
//     _publishControl('seat/heater2', value);
//   }
//
//   void _updateFan(bool value) {
//     _isInternalFanUpdate = true;
//     setState(() {
//       fanOn = value;
//     });
//     widget.onFanToggle(value);
//     _publishControl('seat/fan', value);
//   }
//
//   // Voice command setters to update UI + callbacks + MQTT/BLE
//   void setHeater1ActiveFromVoice(bool val) {
//     if (!mounted) return;
//     _isInternalHeater1Update = true;
//     setState(() {
//       heaterFront = val;
//     });
//     widget.onHeater1Toggle(val);
//     _publishControl('seat/heater1', val);
//   }
//
//   void setHeater2ActiveFromVoice(bool val) {
//     if (!mounted) return;
//     _isInternalHeater2Update = true;
//     setState(() {
//       heaterRear = val;
//     });
//     widget.onHeater2Toggle(val);
//     _publishControl('seat/heater2', val);
//   }
//
//   void setFanActiveFromVoice(bool val) {
//     if (!mounted) return;
//     _isInternalFanUpdate = true;
//     setState(() {
//       fanOn = val;
//     });
//     widget.onFanToggle(val);
//     _publishControl('seat/fan', val);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = widget.isDark;
//     final textColor = isDark ? Colors.white : Colors.black87;
//     final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//
//     // Show connection status based on MQTT or BLE
//     String connectionLabel;
//     Color connectionColor;
//
//     if (widget.mqttConnected) {
//       connectionLabel = "MQTT Connected";
//       connectionColor = isDark ? Colors.greenAccent : Colors.green.shade900;
//     } else if (widget.bluetoothService.connectionState == BluetoothConnectionState.connected) {
//       connectionLabel = "BLE Connected";
//       connectionColor = isDark ? Colors.blueAccent : Colors.blue.shade900;
//     } else {
//       connectionLabel = "Offline Mode";
//       connectionColor = isDark ? Colors.orangeAccent : Colors.orange.shade900;
//     }
//
//     // ✅ ALWAYS ENABLE CONTROLS - Never disable them
//     final bool canControl = true; // Always true, never disable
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
//               padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Climate Control",
//                                 style: TextStyle(
//                                     color: textColor,
//                                     fontSize: 20,
//                                     fontWeight: FontWeight.bold)),
//                             Text("SmartSeat - Always ready",
//                                 style: TextStyle(
//                                     color: textColor.withOpacity(0.8),
//                                     fontSize: 13)),
//                           ],
//                         ),
//                       ),
//                       Container(
//                         decoration: BoxDecoration(
//                           color: connectionColor,
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//                         child: Row(
//                           children: [
//                             Icon(
//                               widget.mqttConnected
//                                   ? Icons.wifi
//                                   : (widget.bluetoothService.connectionState == BluetoothConnectionState.connected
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
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Heating System',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                   _SystemToggleCard(
//                     label: 'Heater 1',
//                     status: heaterFront ? 'Active' : 'Inactive',
//                     icon: Icons.local_fire_department,
//                     isEnabled: heaterFront,
//                     isDark: isDark,
//                     onChanged: _updateHeater1, // Always enabled
//                   ),
//                   const SizedBox(height: 12),
//                   _SystemToggleCard(
//                     label: 'Heater 2',
//                     status: heaterRear ? 'Active' : 'Inactive',
//                     icon: Icons.local_fire_department,
//                     isEnabled: heaterRear,
//                     isDark: isDark,
//                     onChanged: _updateHeater2, // Always enabled
//                   ),
//                   const SizedBox(height: 24),
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Ventilation System',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                   _SystemToggleCard(
//                     label: 'Fan',
//                     status: fanOn ? 'On' : 'Off',
//                     icon: Icons.air,
//                     isEnabled: fanOn,
//                     isDark: isDark,
//                     onChanged: _updateFan, // Always enabled
//                   ),
//                   const SizedBox(height: 22),
//
//                   // Connection info banner
//                   if (!widget.mqttConnected && widget.bluetoothService.connectionState != BluetoothConnectionState.connected)
//                     Container(
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: isDark ? Colors.orange.shade900.withOpacity(0.3) : Colors.orange.shade100,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(
//                           color: isDark ? Colors.orangeAccent.withOpacity(0.5) : Colors.orange.shade300,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(Icons.info_outline, color: Colors.orange.shade700, size: 20),
//                           const SizedBox(width: 10),
//                           Expanded(
//                             child: Text(
//                               'Offline mode: Controls available but not connected. Commands will be queued.',
//                               style: TextStyle(
//                                 color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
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
// class _SystemToggleCard extends StatelessWidget {
//   final String label;
//   final String status;
//   final IconData icon;
//   final bool isEnabled;
//   final bool isDark;
//   final ValueChanged<bool>? onChanged;
//
//   const _SystemToggleCard({
//     required this.label,
//     required this.status,
//     required this.icon,
//     required this.isEnabled,
//     required this.isDark,
//     this.onChanged,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = isDark ? Colors.white : Colors.black87;
//     return Container(
//       decoration: BoxDecoration(
//         color: cardBg,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(7),
//             margin: const EdgeInsets.only(right: 14),
//             decoration: BoxDecoration(
//               color: Colors.blueGrey.withOpacity(0.16),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Icon(icon, color: Colors.blueAccent, size: 22),
//           ),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(label,
//                     style:
//                     TextStyle(color: textColor, fontWeight: FontWeight.w700)),
//                 const SizedBox(height: 5),
//                 Text('Status: $status',
//                     style:
//                     TextStyle(fontSize: 12, color: textColor.withOpacity(0.5))),
//               ],
//             ),
//           ),
//           Switch(
//             value: isEnabled,
//             onChanged: onChanged,
//             activeColor: Colors.blueAccent,
//             inactiveThumbColor: Colors.blueGrey,
//             inactiveTrackColor: Colors.grey.shade600,
//           ),
//         ],
//       ),
//     );
//   }
// }

// import 'dart:math';
// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
// import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
//
//
// class ClimateScreen extends StatefulWidget {
//   final bool isDark;
//   final double cabinTemp;
//   final int targetTemp;
//   final bool heaterFront;
//   final bool heaterRear;
//   final bool fanOn;
//   final bool mqttConnected;
//   final MQTTService mqttService;
//   final BLEService bluetoothService;
//
//   // Callbacks for relay updates from voice assistant or toggles
//   final Function(bool) onHeater1Toggle;
//   final Function(bool) onHeater2Toggle;
//   final Function(bool) onFanToggle;
//
//   const ClimateScreen({
//     Key? key,
//     required this.isDark,
//     required this.cabinTemp,
//     required this.targetTemp,
//     required this.heaterFront,
//     required this.heaterRear,
//     required this.fanOn,
//     required this.mqttConnected,
//     required this.mqttService,
//     required this.bluetoothService,
//     required this.onHeater1Toggle,
//     required this.onHeater2Toggle,
//     required this.onFanToggle,
//   }) : super(key: key);
//
//   @override
//   State<ClimateScreen> createState() => _ClimateScreenState();
// }
//
// class _ClimateScreenState extends State<ClimateScreen> {
//   late double cabinTemp;
//   late int targetTemp;
//
//   // Internal flags to prevent duplicate MQTT publish during programmatic updates
//   bool _isInternalHeater1Update = false;
//   bool _isInternalHeater2Update = false;
//   bool _isInternalFanUpdate = false;
//
//   // Local states to mirror toggles for UI control
//   late bool heaterFront;
//   late bool heaterRear;
//   late bool fanOn;
//
//   @override
//   void initState() {
//     super.initState();
//     cabinTemp = widget.cabinTemp;
//     targetTemp = widget.targetTemp;
//
//     heaterFront = widget.heaterFront;
//     heaterRear = widget.heaterRear;
//     fanOn = widget.fanOn;
//   }
//
//   @override
//   void didUpdateWidget(ClimateScreen oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.heaterFront != oldWidget.heaterFront) {
//       setState(() {
//         heaterFront = widget.heaterFront;
//       });
//       if (!_isInternalHeater1Update) {
//         _publishControl('seat/heater1', heaterFront);
//       }
//     }
//
//     if (widget.heaterRear != oldWidget.heaterRear) {
//       setState(() {
//         heaterRear = widget.heaterRear;
//       });
//       if (!_isInternalHeater2Update) {
//         _publishControl('seat/heater2', heaterRear);
//       }
//     }
//
//     if (widget.fanOn != oldWidget.fanOn) {
//       setState(() {
//         fanOn = widget.fanOn;
//       });
//       if (!_isInternalFanUpdate) {
//         _publishControl('seat/fan', fanOn);
//       }
//     }
//
//     // Reset all internal flags after processing
//     _isInternalHeater1Update = false;
//     _isInternalHeater2Update = false;
//     _isInternalFanUpdate = false;
//   }
//
//   Future<int?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     final int? userId = prefs.getInt('userId') ?? 0;
//     return userId;
//   }
//
//   // Modified: Added BLE fallback when MQTT is disconnected
//   Future<void> _publishControl(String topic, bool value) async {
//     if (widget.mqttConnected) {
//       // Existing MQTT logic - DO NOT CHANGE
//       final userId = await getUserId();
//       final message = jsonEncode({
//         "userId": userId,
//         "value": value ? 1 : 0,
//         "timestamp": DateTime.now().toIso8601String(),
//       });
//       await widget.mqttService.publishMessage(topic, message);
//     } else {
//       // Fallback: Send via BLE when MQTT is disconnected
//       final userId = await getUserId();
//       final message;
//
//       switch (topic) {
//         case 'seat/heater1':
//           message = jsonEncode({
//             "userId": userId,
//             "topic" : topic,
//             "value": value ? 1 : 0,
//             "timestamp": DateTime.now().toIso8601String(),
//           });
//           break;
//         case 'seat/heater2':
//           message = jsonEncode({
//             "userId": userId,
//             "topic" : topic,
//             "value": value ? 1 : 0,
//             "timestamp": DateTime.now().toIso8601String(),
//           });
//           break;
//         case 'seat/fan':
//           message = jsonEncode({
//             "userId": userId,
//             "topic" : topic,
//             "value": value ? 1 : 0,
//             "timestamp": DateTime.now().toIso8601String(),
//           });
//           break;
//         default:
//           return;
//       }
//       await widget.bluetoothService.sendData(message);
//     }
//   }
//
//   void _updateHeater1(bool value) {
//     _isInternalHeater1Update = true;
//     setState(() {
//       heaterFront = value;
//     });
//     widget.onHeater1Toggle(value);
//     _publishControl('seat/heater1', value);
//   }
//
//   void _updateHeater2(bool value) {
//     _isInternalHeater2Update = true;
//     setState(() {
//       heaterRear = value;
//     });
//     widget.onHeater2Toggle(value);
//     _publishControl('seat/heater2', value);
//   }
//
//   void _updateFan(bool value) {
//     _isInternalFanUpdate = true;
//     setState(() {
//       fanOn = value;
//     });
//     widget.onFanToggle(value);
//     _publishControl('seat/fan', value);
//   }
//
//   // Voice command setters to update UI + callbacks + MQTT/BLE
//   void setHeater1ActiveFromVoice(bool val) {
//     if (!mounted) return;
//     _isInternalHeater1Update = true;
//     setState(() {
//       heaterFront = val;
//     });
//     widget.onHeater1Toggle(val);
//     _publishControl('seat/heater1', val);
//   }
//
//   void setHeater2ActiveFromVoice(bool val) {
//     if (!mounted) return;
//     _isInternalHeater2Update = true;
//     setState(() {
//       heaterRear = val;
//     });
//     widget.onHeater2Toggle(val);
//     _publishControl('seat/heater2', val);
//   }
//
//   void setFanActiveFromVoice(bool val) {
//     if (!mounted) return;
//     _isInternalFanUpdate = true;
//     setState(() {
//       fanOn = val;
//     });
//     widget.onFanToggle(val);
//     _publishControl('seat/fan', val);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = widget.isDark;
//     final textColor = isDark ? Colors.white : Colors.black87;
//     final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//
//     // Show connection status based on MQTT or BLE
//     String connectionLabel;
//     Color connectionColor;
//
//     if (widget.mqttConnected) {
//       connectionLabel = "MQTT Connected";
//       connectionColor = isDark ? Colors.greenAccent : Colors.green.shade900;
//     } else if (widget.bluetoothService.connectionState == BluetoothConnectionState.connected) {
//       connectionLabel = "BLE Connected";
//       connectionColor = isDark ? Colors.blueAccent : Colors.blue.shade900;
//     } else {
//       connectionLabel = "Offline Mode";
//       connectionColor = isDark ? Colors.orangeAccent : Colors.orange.shade900;
//     }
//
//     // ✅ ALWAYS ENABLE CONTROLS - Never disable them
//     final bool canControl = true; // Always true, never disable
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
//               colors: [Colors.white, Color(0xFFE3F2FD)],
//             ),
//           ),
//           child: SingleChildScrollView(
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Climate Control",
//                                 style: TextStyle(
//                                     color: textColor,
//                                     fontSize: 20,
//                                     fontWeight: FontWeight.bold)),
//                             Text("SmartSeat - Always ready",
//                                 style: TextStyle(
//                                     color: textColor.withOpacity(0.8),
//                                     fontSize: 13)),
//                           ],
//                         ),
//                       ),
//                       Container(
//                         decoration: BoxDecoration(
//                           color: connectionColor,
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//                         child: Row(
//                           children: [
//                             Icon(
//                               widget.mqttConnected
//                                   ? Icons.wifi
//                                   : (widget.bluetoothService.connectionState == BluetoothConnectionState.connected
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
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Heating System',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                   _SystemToggleCard(
//                     label: 'Front Heater',
//                     status: heaterFront ? 'Active' : 'Inactive',
//                     icon: Icons.local_fire_department,
//                     isEnabled: heaterFront,
//                     isDark: isDark,
//                     type: _ToggleType.heater,
//                     onChanged: _updateHeater1,
//                   ),
//                   const SizedBox(height: 12),
//                   _SystemToggleCard(
//                     label: 'Rear Heater',
//                     status: heaterRear ? 'Active' : 'Inactive',
//                     icon: Icons.local_fire_department,
//                     isEnabled: heaterRear,
//                     isDark: isDark,
//                     type: _ToggleType.heater,
//                     onChanged: _updateHeater2,
//                   ),
//                   const SizedBox(height: 24),
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 10.0),
//                     child: Text(
//                       'Ventilation System',
//                       style: TextStyle(
//                         color: textColor,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                   _SystemToggleCard(
//                     label: 'Cabin Fan',
//                     status: fanOn ? 'On' : 'Off',
//                     icon: Icons.air,
//                     isEnabled: fanOn,
//                     isDark: isDark,
//                     type: _ToggleType.fan,
//                     onChanged: _updateFan,
//                   ),
//                   const SizedBox(height: 22),
//
//                   // Connection info banner
//                   if (!widget.mqttConnected && widget.bluetoothService.connectionState != BluetoothConnectionState.connected)
//                     AnimatedContainer(
//                       duration: const Duration(milliseconds: 300),
//                       curve: Curves.easeInOut,
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: isDark ? Colors.orange.shade900.withOpacity(0.3) : Colors.orange.shade100,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(
//                           color: isDark ? Colors.orangeAccent.withOpacity(0.5) : Colors.orange.shade300,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(Icons.info_outline, color: Colors.orange.shade700, size: 20),
//                           const SizedBox(width: 10),
//                           Expanded(
//                             child: Text(
//                               'Offline mode: Controls available but not connected. Commands will be queued.',
//                               style: TextStyle(
//                                 color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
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
// enum _ToggleType {
//   heater,
//   fan
// }
//
// class _SystemToggleCard extends StatefulWidget {
//   final String label;
//   final String status;
//   final IconData icon;
//   final bool isEnabled;
//   final bool isDark;
//   final _ToggleType type;
//   final ValueChanged<bool>? onChanged;
//
//   const _SystemToggleCard({
//     required this.label,
//     required this.status,
//     required this.icon,
//     required this.isEnabled,
//     required this.isDark,
//     required this.type,
//     this.onChanged,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_SystemToggleCard> createState() => _SystemToggleCardState();
// }
//
// class _SystemToggleCardState extends State<_SystemToggleCard> with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 8),
//     );
//
//     if (widget.isEnabled) {
//       _controller.repeat();
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _SystemToggleCard oldWidget) {
//     super.didUpdateWidget(oldWidget);
//
//     if (widget.isEnabled != oldWidget.isEnabled) {
//       if (widget.isEnabled) {
//         _controller.repeat();
//       } else {
//         _controller.stop();
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg = widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 250),
//       curve: Curves.easeInOut,
//       decoration: BoxDecoration(
//         color: cardBg,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: widget.isEnabled ? [
//           BoxShadow(
//             color: widget.type == _ToggleType.heater
//                 ? Colors.orangeAccent.withOpacity(0.12)
//                 : Colors.blueAccent.withOpacity(0.12),
//             blurRadius: 18,
//             spreadRadius: 1,
//           )
//         ] : [],
//         border: widget.isEnabled ? Border.all(
//           color: widget.type == _ToggleType.heater
//               ? Colors.orangeAccent.withOpacity(0.4)
//               : Colors.blueAccent.withOpacity(0.4),
//           width: 1.5,
//         ) : null,
//       ),
//       padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
//       child: Row(
//         children: [
//           AnimatedBuilder(
//               animation: _controller,
//               builder: (context, child) {
//
//                 Widget iconWidget = Icon(widget.icon, size: 22);
//
//                 if (widget.type == _ToggleType.fan && widget.isEnabled) {
//                   iconWidget = Transform.rotate(
//                     angle: _controller.value * 2 * pi,
//                     child: iconWidget,
//                   );
//                 }
//
//                 if (widget.type == _ToggleType.heater && widget.isEnabled) {
//                   final flicker = 0.85 + (sin(_controller.value * pi * 6) * 0.15);
//                   iconWidget = Transform.scale(
//                     scale: flicker,
//                     child: Opacity(
//                       opacity: flicker,
//                       child: iconWidget,
//                     ),
//                   );
//                 }
//
//                 return Container(
//                   padding: const EdgeInsets.all(7),
//                   margin: const EdgeInsets.only(right: 14),
//                   decoration: BoxDecoration(
//                     color: Colors.blueGrey.withOpacity(0.16),
//                     borderRadius: BorderRadius.circular(8),
//                     boxShadow: widget.isEnabled ? [
//                       BoxShadow(
//                         color: widget.type == _ToggleType.heater
//                             ? Colors.orangeAccent.withOpacity(0.5)
//                             : Colors.blueAccent.withOpacity(0.5),
//                         blurRadius: 12,
//                         spreadRadius: 2,
//                       )
//                     ] : [],
//                   ),
//                   child: iconWidget,
//                 );
//               }
//           ),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(widget.label,
//                     style:
//                     TextStyle(color: textColor, fontWeight: FontWeight.w700)),
//                 const SizedBox(height: 5),
//                 AnimatedSwitcher(
//                   duration: const Duration(milliseconds: 200),
//                   child: Text('Status: ${widget.status}',
//                       key: ValueKey(widget.status),
//                       style:
//                       TextStyle(fontSize: 12, color: textColor.withOpacity(0.5))),
//                 ),
//               ],
//             ),
//           ),
//           Switch(
//             value: widget.isEnabled,
//             onChanged: widget.onChanged,
//             activeColor: widget.type == _ToggleType.heater
//                 ? Colors.orangeAccent
//                 : Colors.blueAccent,
//             inactiveThumbColor: Colors.blueGrey,
//             inactiveTrackColor: Colors.grey.shade600.withOpacity(0.5),
//           ),
//         ],
//       ),
//     );
//   }
// }

import 'dart:math';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';


class ClimateScreen extends StatefulWidget {
  final bool isDark;
  final double cabinTemp;
  final int targetTemp;
  final bool heaterFront;
  final bool heaterRear;
  final bool fanOn;
  final bool mqttConnected;
  final MQTTService mqttService;
  final BLEService bluetoothService;

  // Callbacks for relay updates from voice assistant or toggles
  final Function(bool) onHeater1Toggle;
  final Function(bool) onHeater2Toggle;
  final Function(bool) onFanToggle;

  const ClimateScreen({
    Key? key,
    required this.isDark,
    required this.cabinTemp,
    required this.targetTemp,
    required this.heaterFront,
    required this.heaterRear,
    required this.fanOn,
    required this.mqttConnected,
    required this.mqttService,
    required this.bluetoothService,
    required this.onHeater1Toggle,
    required this.onHeater2Toggle,
    required this.onFanToggle,
  }) : super(key: key);

  @override
  State<ClimateScreen> createState() => _ClimateScreenState();
}

class _ClimateScreenState extends State<ClimateScreen> {
  late double cabinTemp;
  late int targetTemp;

  // Internal flags to prevent duplicate MQTT publish during programmatic updates
  bool _isInternalHeater1Update = false;
  bool _isInternalHeater2Update = false;
  bool _isInternalFanUpdate = false;

  // Local states to mirror toggles for UI control
  late bool heaterFront;
  late bool heaterRear;
  late bool fanOn;

  @override
  void initState() {
    super.initState();
    cabinTemp = widget.cabinTemp;
    targetTemp = widget.targetTemp;

    heaterFront = widget.heaterFront;
    heaterRear = widget.heaterRear;
    fanOn = widget.fanOn;
  }

  @override
  void didUpdateWidget(ClimateScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.heaterFront != oldWidget.heaterFront) {
      setState(() {
        heaterFront = widget.heaterFront;
      });
      if (!_isInternalHeater1Update) {
        _publishControl('seat/heater1', heaterFront);
      }
    }

    if (widget.heaterRear != oldWidget.heaterRear) {
      setState(() {
        heaterRear = widget.heaterRear;
      });
      if (!_isInternalHeater2Update) {
        _publishControl('seat/heater2', heaterRear);
      }
    }

    if (widget.fanOn != oldWidget.fanOn) {
      setState(() {
        fanOn = widget.fanOn;
      });
      if (!_isInternalFanUpdate) {
        _publishControl('seat/fan', fanOn);
      }
    }

    // Reset all internal flags after processing
    _isInternalHeater1Update = false;
    _isInternalHeater2Update = false;
    _isInternalFanUpdate = false;
  }

  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId') ?? 0;
    return userId;
  }

  // Modified: Added BLE fallback when MQTT is disconnected
  Future<void> _publishControl(String topic, bool value) async {
    if (widget.mqttConnected) {
      // Existing MQTT logic - DO NOT CHANGE
      final userId = await getUserId();
      final message = jsonEncode({
        "userId": userId,
        "value": value ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
      });
      await widget.mqttService.publishMessage(topic, message);
    } else {
      // Fallback: Send via BLE when MQTT is disconnected
      final userId = await getUserId();
      final message;

      switch (topic) {
        case 'seat/heater1':
            message = jsonEncode({
              "userId": userId,
              "topic" : topic,
              "value": value ? 1 : 0,
              "timestamp": DateTime.now().toIso8601String(),
            });
          break;
        case 'seat/heater2':
          message = jsonEncode({
            "userId": userId,
            "topic" : topic,
            "value": value ? 1 : 0,
            "timestamp": DateTime.now().toIso8601String(),
          });
          break;
        case 'seat/fan':
          message = jsonEncode({
            "userId": userId,
            "topic" : topic,
            "value": value ? 1 : 0,
            "timestamp": DateTime.now().toIso8601String(),
          });
          break;
        default:
          return;
      }
      await widget.bluetoothService.sendData(message);
    }
  }

  void _updateHeater1(bool value) {
    _isInternalHeater1Update = true;
    setState(() {
      heaterFront = value;
    });
    widget.onHeater1Toggle(value);
    _publishControl('seat/heater1', value);
  }

  void _updateHeater2(bool value) {
    _isInternalHeater2Update = true;
    setState(() {
      heaterRear = value;
    });
    widget.onHeater2Toggle(value);
    _publishControl('seat/heater2', value);
  }

  void _updateFan(bool value) {
    _isInternalFanUpdate = true;
    setState(() {
      fanOn = value;
    });
    widget.onFanToggle(value);
    _publishControl('seat/fan', value);
  }

  // Voice command setters to update UI + callbacks + MQTT/BLE
  void setHeater1ActiveFromVoice(bool val) {
    if (!mounted) return;
    _isInternalHeater1Update = true;
    setState(() {
      heaterFront = val;
    });
    widget.onHeater1Toggle(val);
    _publishControl('seat/heater1', val);
  }

  void setHeater2ActiveFromVoice(bool val) {
    if (!mounted) return;
    _isInternalHeater2Update = true;
    setState(() {
      heaterRear = val;
    });
    widget.onHeater2Toggle(val);
    _publishControl('seat/heater2', val);
  }

  void setFanActiveFromVoice(bool val) {
    if (!mounted) return;
    _isInternalFanUpdate = true;
    setState(() {
      fanOn = val;
    });
    widget.onFanToggle(val);
    _publishControl('seat/fan', val);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;

    // Show connection status based on MQTT or BLE
    String connectionLabel;
    Color connectionColor;

    if (widget.mqttConnected) {
      connectionLabel = "Server Connected";
      connectionColor = isDark ? Colors.greenAccent : Colors.green.shade900;
    } else if (widget.bluetoothService.connectionState == BluetoothConnectionState.connected) {
      connectionLabel = "Bluetooth Connected";
      connectionColor = isDark ? Colors.blueAccent : Colors.blue.shade900;
    } else {
      connectionLabel = "Offline Mode";
      connectionColor = isDark ? Colors.orangeAccent : Colors.orange.shade900;
    }

    // ✅ ALWAYS ENABLE CONTROLS - Never disable them
    final bool canControl = true; // Always true, never disable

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
              colors: [Colors.white, Color(0xFFE3F2FD)],
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Climate Control",
                                style: TextStyle(
                                    color: textColor,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                            Text("SmartSeat - Always ready",
                                style: TextStyle(
                                    color: textColor.withOpacity(0.8),
                                    fontSize: 13)),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: connectionColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Row(
                          children: [
                            Icon(
                              widget.mqttConnected
                                  ? Icons.wifi
                                  : (widget.bluetoothService.connectionState == BluetoothConnectionState.connected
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
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                      'Heating System',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _SystemToggleCard(
                    label: 'Front Heater',
                    status: heaterFront ? 'Active' : 'Inactive',
                    icon: Icons.local_fire_department,
                    isEnabled: heaterFront,
                    isDark: isDark,
                    type: _ToggleType.heater,
                    onChanged: _updateHeater1,
                  ),
                  const SizedBox(height: 12),
                  _SystemToggleCard(
                    label: 'Rear Heater',
                    status: heaterRear ? 'Active' : 'Inactive',
                    icon: Icons.local_fire_department,
                    isEnabled: heaterRear,
                    isDark: isDark,
                    type: _ToggleType.heater,
                    onChanged: _updateHeater2,
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Text(
                      'Ventilation System',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _SystemToggleCard(
                    label: 'Cabin Fan',
                    status: fanOn ? 'On' : 'Off',
                    icon: Icons.air,
                    isEnabled: fanOn,
                    isDark: isDark,
                    type: _ToggleType.fan,
                    onChanged: _updateFan,
                  ),
                  const SizedBox(height: 22),

                  // Connection info banner
                  if (!widget.mqttConnected && widget.bluetoothService.connectionState != BluetoothConnectionState.connected)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.orange.shade900.withOpacity(0.3) : Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.orangeAccent.withOpacity(0.5) : Colors.orange.shade300,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.orange.shade700, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Offline mode: Controls available but not connected. Commands will be queued.',
                              style: TextStyle(
                                color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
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

enum _ToggleType {
  heater,
  fan
}

class _SystemToggleCard extends StatefulWidget {
  final String label;
  final String status;
  final IconData icon;
  final bool isEnabled;
  final bool isDark;
  final _ToggleType type;
  final ValueChanged<bool>? onChanged;

  const _SystemToggleCard({
    required this.label,
    required this.status,
    required this.icon,
    required this.isEnabled,
    required this.isDark,
    required this.type,
    this.onChanged,
    Key? key,
  }) : super(key: key);

  @override
  State<_SystemToggleCard> createState() => _SystemToggleCardState();
}

class _SystemToggleCardState extends State<_SystemToggleCard> with TickerProviderStateMixin {
  late AnimationController _controller;

  // NEW: Popup effect animation controller
  late AnimationController _popupController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _elevationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    // NEW: Initialize popup animation controller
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
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _SystemToggleCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isEnabled != oldWidget.isEnabled) {
      if (widget.isEnabled) {
        _controller.repeat();
        // NEW: Trigger popup effect when turned ON
        _triggerPopupEffect();
      } else {
        _controller.stop();
        // Reset popup if turning off
        _popupController.reset();
      }
    }
  }

  // NEW: Popup effect trigger method
  void _triggerPopupEffect() {
    _popupController.forward().then((_) {
      // Hold the popup state for 1.5 seconds
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && widget.isEnabled) {
          _popupController.reverse();
        }
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _popupController.dispose(); // NEW: Dispose popup controller
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;

    // NEW: Wrap with AnimatedBuilder for popup effect
    return AnimatedBuilder(
      animation: _popupController,
      builder: (context, child) {
        final bool isPopupActive = _popupController.value > 0;

        // Calculate popup glow color
        final popupGlowColor = widget.type == _ToggleType.heater
            ? Colors.orangeAccent
            : Colors.blueAccent;

        return Transform.scale(
          scale: _scaleAnimation.value,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                // Normal shadow when enabled
                if (widget.isEnabled && !isPopupActive)
                  BoxShadow(
                    color: widget.type == _ToggleType.heater
                        ? Colors.orangeAccent.withOpacity(0.12)
                        : Colors.blueAccent.withOpacity(0.12),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                // NEW: Enhanced popup glow shadow
                if (isPopupActive)
                  BoxShadow(
                    color: popupGlowColor.withOpacity(0.3 + (_glowAnimation.value * 0.4)),
                    blurRadius: 25 + (_elevationAnimation.value),
                    spreadRadius: 3 + (_glowAnimation.value * 5),
                  ),
                if (isPopupActive)
                  BoxShadow(
                    color: popupGlowColor.withOpacity(0.2 * _glowAnimation.value),
                    blurRadius: 40,
                    spreadRadius: 8,
                  ),
              ],
              border: Border.all(
                color: isPopupActive
                    ? popupGlowColor.withOpacity(0.8)
                    : (widget.isEnabled
                    ? (widget.type == _ToggleType.heater
                    ? Colors.orangeAccent.withOpacity(0.4)
                    : Colors.blueAccent.withOpacity(0.4))
                    : Colors.transparent),
                width: isPopupActive ? 2.5 : 1.5,
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            child: Row(
              children: [
                AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {

                      Widget iconWidget = Icon(widget.icon, size: 22);

                      if (widget.type == _ToggleType.fan && widget.isEnabled) {
                        iconWidget = Transform.rotate(
                          angle: _controller.value * 2 * pi,
                          child: iconWidget,
                        );
                      }

                      if (widget.type == _ToggleType.heater && widget.isEnabled) {
                        final flicker = 0.85 + (sin(_controller.value * pi * 6) * 0.15);
                        iconWidget = Transform.scale(
                          scale: flicker,
                          child: Opacity(
                            opacity: flicker,
                            child: iconWidget,
                          ),
                        );
                      }

                      // NEW: Extra scale and glow during popup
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
                                  color: widget.type == _ToggleType.heater
                                      ? Colors.orangeAccent.withOpacity(0.5 + (_glowAnimation.value * 0.3))
                                      : Colors.blueAccent.withOpacity(0.5 + (_glowAnimation.value * 0.3)),
                                  blurRadius: 12 + (_glowAnimation.value * 10),
                                  spreadRadius: 2 + (_glowAnimation.value * 3),
                                ),
                            ],
                          ),
                          child: iconWidget,
                        ),
                      );
                    }
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // NEW: Animated text during popup
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                          fontSize: isPopupActive ? 15 : 14,
                        ),
                        child: Text(widget.label),
                      ),
                      const SizedBox(height: 5),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          // NEW: Show "Activated!" during popup
                          isPopupActive ? '✓ Activated!' : 'Status: ${widget.status}',
                          key: ValueKey(isPopupActive ? 'popup' : widget.status),
                          style: TextStyle(
                            fontSize: 12,
                            color: isPopupActive
                                ? (widget.type == _ToggleType.heater
                                ? Colors.orangeAccent
                                : Colors.blueAccent)
                                : textColor.withOpacity(0.5),
                            fontWeight: isPopupActive ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: widget.isEnabled,
                  onChanged: widget.onChanged,
                  activeColor: widget.type == _ToggleType.heater
                      ? Colors.orangeAccent
                      : Colors.blueAccent,
                  inactiveThumbColor: Colors.blueGrey,
                  inactiveTrackColor: Colors.grey.shade600.withOpacity(0.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}