//
//
//
//
//
//
//
// import 'dart:async';
// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';
// import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
//
// class CompleteBluetoothScanner extends StatefulWidget {
//   final bool isDark;
//
//   const CompleteBluetoothScanner({
//     super.key,
//     this.isDark = true,
//   });
//
//   @override
//   State<CompleteBluetoothScanner> createState() =>
//       _CompleteBluetoothScannerState();
// }
//
// class _CompleteBluetoothScannerState extends State<CompleteBluetoothScanner> {
//   final BLEService _bluetoothService = BLEService();
//
//   // Data communication
//   final TextEditingController _sendDataController = TextEditingController();
//
//   StreamSubscription? _statusSubscription;
//   StreamSubscription? _connectionSubscription;
//
//   // Local state for auto-reconnect to ensure UI updates
//   bool _autoReconnect = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _bluetoothService.initialize();
//
//     // Initialize local auto-reconnect state
//     _autoReconnect = _bluetoothService.autoReconnect;
//
//     // Listen to status updates
//     _statusSubscription = _bluetoothService.statusStream.listen((status) {
//       _showSnackBar(status);
//     });
//
//     // Listen to connection state changes to refresh UI
//     _connectionSubscription =
//         _bluetoothService.connectionStateStream.listen((state) {
//           if (mounted) {
//             setState(() {
//               // Sync auto-reconnect state when connection changes
//               _autoReconnect = _bluetoothService.autoReconnect;
//             });
//           }
//         });
//   }
//
//   @override
//   void dispose() {
//     _statusSubscription?.cancel();
//     _connectionSubscription?.cancel();
//     _sendDataController.dispose();
//     super.dispose();
//   }
//
//   // ============= AUTO-RECONNECT TOGGLE HANDLER =============
//   void _onAutoReconnectToggle(bool value) {
//     _bluetoothService.toggleAutoReconnect(value);
//     if (mounted) {
//       setState(() {
//         _autoReconnect = value;
//       });
//     }
//   }
//
//   // ============= UI HELPERS =============
//   void _showSnackBar(String message) {
//     if (!mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         duration: const Duration(seconds: 2),
//         behavior: SnackBarBehavior.floating,
//         // backgroundColor:
//         // widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade700,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       ),
//     );
//   }
//
//   String _getConnectionStateText(BluetoothConnectionState state) {
//     switch (state) {
//       case BluetoothConnectionState.connected:
//         return 'Connected';
//       case BluetoothConnectionState.disconnected:
//         return 'Disconnected';
//       case BluetoothConnectionState.connecting:
//         return 'Connecting...';
//       case BluetoothConnectionState.disconnecting:
//         return 'Disconnecting...';
//       default:
//         return 'Unknown';
//     }
//   }
//
//   Color _getConnectionColor(BluetoothConnectionState state) {
//     switch (state) {
//       case BluetoothConnectionState.connected:
//         return Colors.green;
//       case BluetoothConnectionState.disconnected:
//         return Colors.red;
//       case BluetoothConnectionState.connecting:
//       case BluetoothConnectionState.disconnecting:
//         return Colors.orange;
//       default:
//         return Colors.grey;
//     }
//   }
//
//   String _formatUuid(String uuid) {
//     if (uuid.length > 8) {
//       return '${uuid.substring(0, 8)}...';
//     }
//     return uuid;
//   }
//
//   String _getCharacteristicProperties(BluetoothCharacteristic characteristic) {
//     List<String> properties = [];
//     if (characteristic.properties.read) properties.add('R');
//     if (characteristic.properties.write) properties.add('W');
//     if (characteristic.properties.writeWithoutResponse) properties.add('W-NR');
//     if (characteristic.properties.notify) properties.add('N');
//     if (characteristic.properties.indicate) properties.add('I');
//
//     return properties.isEmpty ? 'None' : properties.join(' | ');
//   }
//
//   // ============= BUILD UI =============
//   @override
//   Widget build(BuildContext context) {
//     final isDark = widget.isDark;
//     final textColor = isDark ? Colors.white : Colors.black87;
//     final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//
//     return Theme(
//       data: isDark ? ThemeData.dark() : ThemeData.light(),
//       child: Scaffold(
//         extendBodyBehindAppBar: true,
//         appBar: AppBar(
//           title: Text(
//             'BLE Controller',
//             style: TextStyle(
//               color: textColor,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           backgroundColor: Colors.transparent,
//           elevation: 0,
//           iconTheme: IconThemeData(color: textColor),
//           actions: [
//             StreamBuilder<BluetoothConnectionState>(
//               stream: _bluetoothService.connectionStateStream,
//               initialData: _bluetoothService.connectionState,
//               builder: (context, snapshot) {
//                 final isConnected =
//                     snapshot.data == BluetoothConnectionState.connected;
//                 if (isConnected) {
//                   return Container(
//                     margin: const EdgeInsets.only(right: 8),
//                     decoration: BoxDecoration(
//                       color: Colors.red.withOpacity(0.2),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: IconButton(
//                       icon: const Icon(Icons.bluetooth_disabled,
//                           color: Colors.redAccent),
//                       onPressed: () => _bluetoothService.disconnectDevice(),
//                       tooltip: 'Disconnect',
//                     ),
//                   );
//                 }
//                 return const SizedBox.shrink();
//               },
//             ),
//             PopupMenuButton<String>(
//               icon: Icon(Icons.more_vert, color: textColor),
//               color: cardBg,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12)),
//               onSelected: (value) async {
//                 if (value == 'clear_device') {
//                   await _bluetoothService.clearSavedDevice();
//                   if (mounted) setState(() {});
//                 } else if (value == 'refresh_services') {
//                   await _bluetoothService.discoverServices();
//                   if (mounted) setState(() {});
//                 }
//               },
//               itemBuilder: (context) => [
//                 PopupMenuItem(
//                   value: 'clear_device',
//                   child: Row(
//                     children: [
//                       Icon(Icons.delete_outline, color: textColor, size: 20),
//                       const SizedBox(width: 12),
//                       Text('Clear Saved Device',
//                           style: TextStyle(color: textColor)),
//                     ],
//                   ),
//                 ),
//                 PopupMenuItem(
//                   value: 'refresh_services',
//                   enabled: _bluetoothService.connectedDevice != null,
//                   child: Row(
//                     children: [
//                       Icon(Icons.refresh, color: textColor, size: 20),
//                       const SizedBox(width: 12),
//                       Text('Refresh Services',
//                           style: TextStyle(color: textColor)),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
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
//           child: SafeArea(
//             child: Column(
//               children: [
//                 // Connection Status Header
//                 _buildConnectionHeader(isDark, textColor, cardBg),
//
//                 // Main Content
//                 Expanded(
//                   child: StreamBuilder<BluetoothConnectionState>(
//                     stream: _bluetoothService.connectionStateStream,
//                     initialData: _bluetoothService.connectionState,
//                     builder: (context, snapshot) {
//                       final isConnected =
//                           snapshot.data == BluetoothConnectionState.connected;
//                       return isConnected
//                           ? _buildControlView(isDark, textColor, cardBg)
//                           : _buildScanView(isDark, textColor, cardBg);
//                     },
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
//   // ============= CONNECTION HEADER =============
//   Widget _buildConnectionHeader(bool isDark, Color textColor, Color cardBg) {
//     return StreamBuilder<BluetoothConnectionState>(
//       stream: _bluetoothService.connectionStateStream,
//       initialData: _bluetoothService.connectionState,
//       builder: (context, snapshot) {
//         final connectionState =
//             snapshot.data ?? BluetoothConnectionState.disconnected;
//         final isConnected =
//             connectionState == BluetoothConnectionState.connected;
//
//         String connectionLabel;
//         Color connectionColor;
//         IconData connectionIcon;
//
//         switch (connectionState) {
//           case BluetoothConnectionState.connected:
//             connectionLabel = "BLE Connected";
//             connectionColor =
//             isDark ? Colors.greenAccent : Colors.green.shade900;
//             connectionIcon = Icons.bluetooth_connected;
//             break;
//           case BluetoothConnectionState.connecting:
//             connectionLabel = "Connecting...";
//             connectionColor =
//             isDark ? Colors.orangeAccent : Colors.orange.shade900;
//             connectionIcon = Icons.bluetooth_searching;
//             break;
//           case BluetoothConnectionState.disconnecting:
//             connectionLabel = "Disconnecting...";
//             connectionColor =
//             isDark ? Colors.orangeAccent : Colors.orange.shade900;
//             connectionIcon = Icons.bluetooth_disabled;
//             break;
//           default:
//             connectionLabel = "Disconnected";
//             connectionColor = isDark ? Colors.redAccent : Colors.red.shade900;
//             connectionIcon = Icons.bluetooth_disabled;
//         }
//
//         return Container(
//           margin: const EdgeInsets.all(16),
//           padding: const EdgeInsets.all(16),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(16),
//             boxShadow: [
//               if (isConnected)
//                 BoxShadow(
//                   color: Colors.greenAccent.withOpacity(0.2),
//                   blurRadius: 20,
//                   spreadRadius: 2,
//                 ),
//             ],
//             border: Border.all(
//               color: isConnected
//                   ? Colors.greenAccent.withOpacity(0.4)
//                   : Colors.transparent,
//               width: 1.5,
//             ),
//           ),
//           child: Column(
//             children: [
//               Row(
//                 children: [
//                   _AnimatedBluetoothIcon(
//                     isConnected: isConnected,
//                     connectionIcon: connectionIcon,
//                     isDark: isDark,
//                   ),
//                   const SizedBox(width: 14),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           _bluetoothService.connectedDevice?.platformName ??
//                               'No Device',
//                           style: TextStyle(
//                             color: textColor,
//                             fontSize: 16,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           _getConnectionStateText(connectionState),
//                           style: TextStyle(
//                             color: textColor.withOpacity(0.6),
//                             fontSize: 13,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   Container(
//                     decoration: BoxDecoration(
//                       color: connectionColor,
//                       borderRadius: BorderRadius.circular(16),
//                     ),
//                     padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(connectionIcon, color: Colors.white, size: 14),
//                         const SizedBox(width: 5),
//                         Text(
//                           connectionLabel,
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 11,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 14),
//
//               // ============= FIXED AUTO-RECONNECT TOGGLE =============
//               _AutoReconnectToggle(
//                 isDark: isDark,
//                 textColor: textColor,
//                 isEnabled: _autoReconnect,
//                 onChanged: _onAutoReconnectToggle,
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   // ============= SCAN VIEW =============
//   Widget _buildScanView(bool isDark, Color textColor, Color cardBg) {
//     return Column(
//       children: [
//         // Scan Button
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 16.0),
//           child: StreamBuilder<bool>(
//             stream: _bluetoothService.scanStateStream,
//             initialData: _bluetoothService.isScanning,
//             builder: (context, snapshot) {
//               final isScanning = snapshot.data ?? false;
//
//               return _ScanButton(
//                 isScanning: isScanning,
//                 isDark: isDark,
//                 onPressed: isScanning
//                     ? () => _bluetoothService.stopScan()
//                     : () => _bluetoothService.startScan(),
//               );
//             },
//           ),
//         ),
//
//         const SizedBox(height: 16),
//
//         // Section Header
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 16.0),
//           child: Row(
//             children: [
//               Text(
//                 'Discovered Devices',
//                 style: TextStyle(
//                   color: textColor,
//                   fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                 ),
//               ),
//               const Spacer(),
//               StreamBuilder<List<ScanResult>>(
//                 stream: _bluetoothService.scanResultsStream,
//                 initialData: _bluetoothService.scanResults,
//                 builder: (context, snapshot) {
//                   final count = snapshot.data?.length ?? 0;
//                   return Container(
//                     padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                     decoration: BoxDecoration(
//                       color: isDark
//                           ? Colors.blueAccent.withOpacity(0.2)
//                           : Colors.blue.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       '$count found',
//                       style: const TextStyle(
//                         color: Colors.blueAccent,
//                         fontSize: 12,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ],
//           ),
//         ),
//
//         const SizedBox(height: 12),
//
//         // Device List
//         Expanded(
//           child: StreamBuilder<List<ScanResult>>(
//             stream: _bluetoothService.scanResultsStream,
//             initialData: _bluetoothService.scanResults,
//             builder: (context, snapshot) {
//               final scanResults = snapshot.data ?? [];
//               return _buildDeviceList(scanResults, isDark, textColor, cardBg);
//             },
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildDeviceList(
//       List<ScanResult> scanResults, bool isDark, Color textColor, Color cardBg) {
//     if (scanResults.isEmpty) {
//       return StreamBuilder<bool>(
//         stream: _bluetoothService.scanStateStream,
//         initialData: _bluetoothService.isScanning,
//         builder: (context, snapshot) {
//           final isScanning = snapshot.data ?? false;
//
//           return Center(
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 _PulsingBluetoothIcon(isScanning: isScanning, isDark: isDark),
//                 const SizedBox(height: 24),
//                 Text(
//                   isScanning ? 'Scanning for devices...' : 'No devices found',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 16,
//                     color: textColor,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   isScanning
//                       ? 'Looking for nearby BLE devices'
//                       : 'Tap "Start Scan" to begin',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 13,
//                     color: textColor.withOpacity(0.5),
//                   ),
//                 ),
//               ],
//             ),
//           );
//         },
//       );
//     }
//
//     return ListView.builder(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       itemCount: scanResults.length,
//       itemBuilder: (context, index) {
//         final result = scanResults[index];
//         final device = result.device;
//         final rssi = result.rssi;
//         final deviceName = device.platformName.isNotEmpty
//             ? device.platformName
//             : 'Unknown Device';
//
//         return _DeviceCard(
//           deviceName: deviceName,
//           deviceId: device.remoteId.str,
//           rssi: rssi,
//           isDark: isDark,
//           isConnecting: _bluetoothService.isConnecting,
//           onConnect: () => _bluetoothService.connectToDevice(device),
//         );
//       },
//     );
//   }
//
//   // ============= CONTROL VIEW =============
//   Widget _buildControlView(bool isDark, Color textColor, Color cardBg) {
//     return SingleChildScrollView(
//       child: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             // Section Header
//             Padding(
//               padding: const EdgeInsets.only(bottom: 12.0),
//               child: Text(
//                 'LED Control',
//                 style: TextStyle(
//                   color: textColor,
//                   fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                 ),
//               ),
//             ),
//
//             // LED Control Card
//             _ControlToggleCard(
//               label: 'LED ON',
//               status: 'Send command: 1',
//               icon: Icons.lightbulb,
//               isDark: isDark,
//               type: _ControlType.ledOn,
//               onPressed: _bluetoothService.selectedCharacteristic != null
//                   ? () => _bluetoothService.sendData('1')
//                   : null,
//             ),
//
//             const SizedBox(height: 12),
//
//             _ControlToggleCard(
//               label: 'LED OFF',
//               status: 'Send command: 0',
//               icon: Icons.lightbulb_outline,
//               isDark: isDark,
//               type: _ControlType.ledOff,
//               onPressed: _bluetoothService.selectedCharacteristic != null
//                   ? () => _bluetoothService.sendData('0')
//                   : null,
//             ),
//
//             const SizedBox(height: 24),
//
//             // Custom Data Section
//             Padding(
//               padding: const EdgeInsets.only(bottom: 12.0),
//               child: Text(
//                 'Custom Data',
//                 style: TextStyle(
//                   color: textColor,
//                   fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                 ),
//               ),
//             ),
//
//             // Custom Data Send Card
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: cardBg,
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(
//                   color: isDark
//                       ? Colors.blueAccent.withOpacity(0.2)
//                       : Colors.blue.withOpacity(0.2),
//                 ),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: Colors.blueAccent.withOpacity(0.2),
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: const Icon(
//                           Icons.send,
//                           color: Colors.blueAccent,
//                           size: 20,
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Text(
//                         'Send Custom Data',
//                         style: TextStyle(
//                           color: textColor,
//                           fontWeight: FontWeight.w600,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 16),
//                   Row(
//                     children: [
//                       Expanded(
//                         child: TextField(
//                           controller: _sendDataController,
//                           style: TextStyle(color: textColor),
//                           decoration: InputDecoration(
//                             hintText: 'Enter data to send',
//                             hintStyle: TextStyle(
//                               color: textColor.withOpacity(0.4),
//                             ),
//                             filled: true,
//                             fillColor: isDark
//                                 ? Colors.blueGrey.withOpacity(0.2)
//                                 : Colors.white,
//                             border: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(12),
//                               borderSide: BorderSide.none,
//                             ),
//                             contentPadding: const EdgeInsets.symmetric(
//                               horizontal: 16,
//                               vertical: 14,
//                             ),
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Container(
//                         decoration: BoxDecoration(
//                           gradient: const LinearGradient(
//                             colors: [Colors.blueAccent, Colors.blue],
//                           ),
//                           borderRadius: BorderRadius.circular(12),
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.blueAccent.withOpacity(0.3),
//                               blurRadius: 10,
//                               offset: const Offset(0, 4),
//                             ),
//                           ],
//                         ),
//                         child: Material(
//                           color: Colors.transparent,
//                           child: InkWell(
//                             onTap:
//                             _bluetoothService.selectedCharacteristic != null
//                                 ? () {
//                               final data = _sendDataController.text;
//                               if (data.isNotEmpty) {
//                                 _bluetoothService.sendData(data);
//                                 _sendDataController.clear();
//                               }
//                             }
//                                 : null,
//                             borderRadius: BorderRadius.circular(12),
//                             child: const Padding(
//                               padding: EdgeInsets.all(14),
//                               child: Icon(
//                                 Icons.send,
//                                 color: Colors.white,
//                                 size: 22,
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//
//             const SizedBox(height: 24),
//
//             // Communication Log Section
//             Padding(
//               padding: const EdgeInsets.only(bottom: 12.0),
//               child: Row(
//                 children: [
//                   Text(
//                     'Communication Log',
//                     style: TextStyle(
//                       color: textColor,
//                       fontWeight: FontWeight.bold,
//                       fontSize: 15,
//                     ),
//                   ),
//                   const Spacer(),
//                   GestureDetector(
//                     onTap: () {
//                       setState(() {});
//                     },
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 10, vertical: 5),
//                       decoration: BoxDecoration(
//                         color: isDark
//                             ? Colors.redAccent.withOpacity(0.2)
//                             : Colors.red.withOpacity(0.1),
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: const Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             Icons.clear_all,
//                             color: Colors.redAccent,
//                             size: 16,
//                           ),
//                           SizedBox(width: 4),
//                           Text(
//                             'Clear',
//                             style: TextStyle(
//                               color: Colors.redAccent,
//                               fontSize: 12,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//
//             // Log Container
//             Container(
//               height: 180,
//               padding: const EdgeInsets.all(14),
//               decoration: BoxDecoration(
//                 color: cardBg,
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(
//                   color: isDark
//                       ? Colors.blueGrey.withOpacity(0.3)
//                       : Colors.grey.withOpacity(0.3),
//                 ),
//               ),
//               child: SingleChildScrollView(
//                 reverse: true,
//                 child: Text(
//                   _bluetoothService.receivedData.isEmpty
//                       ? 'No data received yet...'
//                       : _bluetoothService.receivedData,
//                   style: TextStyle(
//                     fontFamily: 'monospace',
//                     fontSize: 12,
//                     color: _bluetoothService.receivedData.isEmpty
//                         ? textColor.withOpacity(0.4)
//                         : textColor.withOpacity(0.8),
//                   ),
//                 ),
//               ),
//             ),
//
//             const SizedBox(height: 24),
//
//             // Services Section
//             Padding(
//               padding: const EdgeInsets.only(bottom: 12.0),
//               child: Text(
//                 'Services & Characteristics',
//                 style: TextStyle(
//                   color: textColor,
//                   fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                 ),
//               ),
//             ),
//
//             // Services List
//             StreamBuilder<List<BluetoothService>>(
//               stream: _bluetoothService.servicesStream,
//               initialData: _bluetoothService.services,
//               builder: (context, snapshot) {
//                 return _buildServicesList(
//                   snapshot.data ?? [],
//                   isDark,
//                   textColor,
//                   cardBg,
//                 );
//               },
//             ),
//
//             const SizedBox(height: 24),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildServicesList(
//       List<BluetoothService> services,
//       bool isDark,
//       Color textColor,
//       Color cardBg,
//       ) {
//     if (services.isEmpty) {
//       return Container(
//         padding: const EdgeInsets.all(24),
//         decoration: BoxDecoration(
//           color: cardBg,
//           borderRadius: BorderRadius.circular(16),
//         ),
//         child: Center(
//           child: Column(
//             children: [
//               Icon(
//                 Icons.device_hub,
//                 size: 40,
//                 color: textColor.withOpacity(0.3),
//               ),
//               const SizedBox(height: 12),
//               Text(
//                 'No services discovered',
//                 style: TextStyle(
//                   color: textColor.withOpacity(0.5),
//                   fontSize: 14,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       );
//     }
//
//     return Column(
//       children: services.map((service) {
//         return Container(
//           margin: const EdgeInsets.only(bottom: 12),
//           decoration: BoxDecoration(
//             color: cardBg,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(
//               color: isDark
//                   ? Colors.blueGrey.withOpacity(0.3)
//                   : Colors.grey.withOpacity(0.2),
//             ),
//           ),
//           child: Theme(
//             data: Theme.of(context).copyWith(
//               dividerColor: Colors.transparent,
//             ),
//             child: ExpansionTile(
//               tilePadding:
//               const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
//               childrenPadding: const EdgeInsets.only(bottom: 8),
//               leading: Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: Colors.purpleAccent.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: const Icon(
//                   Icons.developer_board,
//                   color: Colors.purpleAccent,
//                   size: 20,
//                 ),
//               ),
//               title: Text(
//                 'Service',
//                 style: TextStyle(
//                   color: textColor,
//                   fontWeight: FontWeight.w600,
//                   fontSize: 14,
//                 ),
//               ),
//               subtitle: Text(
//                 _formatUuid(service.uuid.toString()),
//                 style: TextStyle(
//                   color: textColor.withOpacity(0.5),
//                   fontSize: 11,
//                 ),
//               ),
//               iconColor: textColor.withOpacity(0.5),
//               collapsedIconColor: textColor.withOpacity(0.5),
//               children: service.characteristics.map((characteristic) {
//                 final isSelected =
//                     _bluetoothService.selectedCharacteristic?.uuid ==
//                         characteristic.uuid;
//
//                 return Container(
//                   margin:
//                   const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: isSelected
//                         ? Colors.greenAccent.withOpacity(0.15)
//                         : (isDark
//                         ? Colors.blueGrey.withOpacity(0.15)
//                         : Colors.white),
//                     borderRadius: BorderRadius.circular(12),
//                     border: isSelected
//                         ? Border.all(
//                       color: Colors.greenAccent.withOpacity(0.5),
//                       width: 1.5,
//                     )
//                         : null,
//                   ),
//                   child: ListTile(
//                     dense: true,
//                     contentPadding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                     title: Text(
//                       _formatUuid(characteristic.uuid.toString()),
//                       style: TextStyle(
//                         color: textColor,
//                         fontSize: 12,
//                         fontWeight:
//                         isSelected ? FontWeight.w600 : FontWeight.normal,
//                       ),
//                     ),
//                     subtitle: Text(
//                       _getCharacteristicProperties(characteristic),
//                       style: TextStyle(
//                         color: textColor.withOpacity(0.5),
//                         fontSize: 10,
//                       ),
//                     ),
//                     trailing: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         if (characteristic.properties.read)
//                           _CharacteristicButton(
//                             icon: Icons.download,
//                             color: Colors.blueAccent,
//                             onTap: () => _bluetoothService
//                                 .readCharacteristic(characteristic),
//                             tooltip: 'Read',
//                           ),
//                         if (characteristic.properties.notify ||
//                             characteristic.properties.indicate)
//                           _CharacteristicButton(
//                             icon: isSelected
//                                 ? Icons.notifications_active
//                                 : Icons.notifications,
//                             color: Colors.orangeAccent,
//                             onTap: () => _bluetoothService
//                                 .subscribeToCharacteristic(characteristic),
//                             tooltip: 'Subscribe',
//                           ),
//                         if (characteristic.properties.write ||
//                             characteristic.properties.writeWithoutResponse)
//                           _CharacteristicButton(
//                             icon: isSelected ? Icons.check_circle : Icons.edit,
//                             color: isSelected
//                                 ? Colors.greenAccent
//                                 : Colors.purpleAccent,
//                             onTap: () {
//                               _bluetoothService
//                                   .selectCharacteristic(characteristic);
//                               setState(() {}); // Refresh UI after selection
//                               _showSnackBar(
//                                   'Characteristic selected for writing');
//                             },
//                             tooltip: 'Select for Write',
//                           ),
//                       ],
//                     ),
//                   ),
//                 );
//               }).toList(),
//             ),
//           ),
//         );
//       }).toList(),
//     );
//   }
// }
//
// // ============= AUTO-RECONNECT TOGGLE WIDGET =============
// class _AutoReconnectToggle extends StatefulWidget {
//   final bool isDark;
//   final Color textColor;
//   final bool isEnabled;
//   final ValueChanged<bool> onChanged;
//
//   const _AutoReconnectToggle({
//     required this.isDark,
//     required this.textColor,
//     required this.isEnabled,
//     required this.onChanged,
//   });
//
//   @override
//   State<_AutoReconnectToggle> createState() => _AutoReconnectToggleState();
// }
//
// class _AutoReconnectToggleState extends State<_AutoReconnectToggle>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _glowAnimation;
//
//   @override
//   void initState() {
//     super.initState();
//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400),
//     );
//
//     _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
//     );
//
//     if (widget.isEnabled) {
//       _animationController.forward();
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AutoReconnectToggle oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.isEnabled != oldWidget.isEnabled) {
//       if (widget.isEnabled) {
//         _animationController.forward();
//       } else {
//         _animationController.reverse();
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: _animationController,
//       builder: (context, child) {
//         return AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//           decoration: BoxDecoration(
//             color: widget.isDark
//                 ? Colors.blueGrey.withOpacity(0.2)
//                 : Colors.blue.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(
//               color: widget.isEnabled
//                   ? Colors.blueAccent.withOpacity(0.4 + (_glowAnimation.value * 0.3))
//                   : Colors.transparent,
//               width: 1.5,
//             ),
//             boxShadow: widget.isEnabled
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.15 * _glowAnimation.value),
//                 blurRadius: 10 + (_glowAnimation.value * 5),
//                 spreadRadius: 1,
//               ),
//             ]
//                 : null,
//           ),
//           child: Row(
//             children: [
//               AnimatedContainer(
//                 duration: const Duration(milliseconds: 200),
//                 padding: const EdgeInsets.all(6),
//                 decoration: BoxDecoration(
//                   color: widget.isEnabled
//                       ? Colors.blueAccent.withOpacity(0.2)
//                       : Colors.grey.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Icon(
//                   Icons.autorenew,
//                   color: widget.isEnabled
//                       ? Colors.blueAccent
//                       : widget.textColor.withOpacity(0.5),
//                   size: 18,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Auto-Reconnect',
//                       style: TextStyle(
//                         color: widget.textColor,
//                         fontSize: 14,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     AnimatedSwitcher(
//                       duration: const Duration(milliseconds: 200),
//                       child: Text(
//                         widget.isEnabled ? 'Enabled' : 'Disabled',
//                         key: ValueKey(widget.isEnabled),
//                         style: TextStyle(
//                           color: widget.isEnabled
//                               ? Colors.blueAccent
//                               : widget.textColor.withOpacity(0.4),
//                           fontSize: 11,
//                           fontWeight: widget.isEnabled
//                               ? FontWeight.w600
//                               : FontWeight.normal,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               Switch(
//                 value: widget.isEnabled,
//                 onChanged: widget.onChanged,
//                 activeColor: Colors.blueAccent,
//                 activeTrackColor: Colors.blueAccent.withOpacity(0.4),
//                 inactiveThumbColor: Colors.blueGrey,
//                 inactiveTrackColor: Colors.grey.shade600.withOpacity(0.5),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ============= CUSTOM WIDGETS =============
//
// class _AnimatedBluetoothIcon extends StatefulWidget {
//   final bool isConnected;
//   final IconData connectionIcon;
//   final bool isDark;
//
//   const _AnimatedBluetoothIcon({
//     required this.isConnected,
//     required this.connectionIcon,
//     required this.isDark,
//   });
//
//   @override
//   State<_AnimatedBluetoothIcon> createState() => _AnimatedBluetoothIconState();
// }
//
// class _AnimatedBluetoothIconState extends State<_AnimatedBluetoothIcon>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     );
//     if (widget.isConnected) {
//       _controller.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedBluetoothIcon oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.isConnected != oldWidget.isConnected) {
//       if (widget.isConnected) {
//         _controller.repeat(reverse: true);
//       } else {
//         _controller.stop();
//         _controller.reset();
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
//     return AnimatedBuilder(
//       animation: _controller,
//       builder: (context, child) {
//         return Container(
//           padding: const EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: widget.isConnected
//                 ? Colors.greenAccent.withOpacity(0.2)
//                 : Colors.blueGrey.withOpacity(0.2),
//             borderRadius: BorderRadius.circular(12),
//             boxShadow: widget.isConnected
//                 ? [
//               BoxShadow(
//                 color: Colors.greenAccent
//                     .withOpacity(0.3 + (_controller.value * 0.2)),
//                 blurRadius: 12 + (_controller.value * 8),
//                 spreadRadius: 1,
//               ),
//             ]
//                 : null,
//           ),
//           child: Icon(
//             widget.connectionIcon,
//             color: widget.isConnected ? Colors.greenAccent : Colors.blueGrey,
//             size: 26,
//           ),
//         );
//       },
//     );
//   }
// }
//
// class _PulsingBluetoothIcon extends StatefulWidget {
//   final bool isScanning;
//   final bool isDark;
//
//   const _PulsingBluetoothIcon({
//     required this.isScanning,
//     required this.isDark,
//   });
//
//   @override
//   State<_PulsingBluetoothIcon> createState() => _PulsingBluetoothIconState();
// }
//
// class _PulsingBluetoothIconState extends State<_PulsingBluetoothIcon>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1500),
//     );
//     if (widget.isScanning) {
//       _controller.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _PulsingBluetoothIcon oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.isScanning != oldWidget.isScanning) {
//       if (widget.isScanning) {
//         _controller.repeat(reverse: true);
//       } else {
//         _controller.stop();
//         _controller.reset();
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
//     return AnimatedBuilder(
//       animation: _controller,
//       builder: (context, child) {
//         return Container(
//           padding: const EdgeInsets.all(24),
//           decoration: BoxDecoration(
//             color: widget.isScanning
//                 ? Colors.blueAccent
//                 .withOpacity(0.1 + (_controller.value * 0.1))
//                 : Colors.blueGrey.withOpacity(0.1),
//             shape: BoxShape.circle,
//             boxShadow: widget.isScanning
//                 ? [
//               BoxShadow(
//                 color: Colors.blueAccent
//                     .withOpacity(0.2 + (_controller.value * 0.2)),
//                 blurRadius: 20 + (_controller.value * 15),
//                 spreadRadius: 5 + (_controller.value * 10),
//               ),
//             ]
//                 : null,
//           ),
//           child: Icon(
//             Icons.bluetooth_searching,
//             size: 60,
//             color: widget.isScanning
//                 ? Colors.blueAccent
//                 : Colors.blueGrey.withOpacity(0.5),
//           ),
//         );
//       },
//     );
//   }
// }
//
// class _ScanButton extends StatefulWidget {
//   final bool isScanning;
//   final bool isDark;
//   final VoidCallback onPressed;
//
//   const _ScanButton({
//     required this.isScanning,
//     required this.isDark,
//     required this.onPressed,
//   });
//
//   @override
//   State<_ScanButton> createState() => _ScanButtonState();
// }
//
// class _ScanButtonState extends State<_ScanButton>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _rotationController;
//
//   @override
//   void initState() {
//     super.initState();
//     _rotationController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     );
//     if (widget.isScanning) {
//       _rotationController.repeat();
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _ScanButton oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.isScanning != oldWidget.isScanning) {
//       if (widget.isScanning) {
//         _rotationController.repeat();
//       } else {
//         _rotationController.stop();
//         _rotationController.reset();
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _rotationController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: widget.onPressed,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 300),
//         padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
//         decoration: BoxDecoration(
//           gradient: widget.isScanning
//               ? LinearGradient(
//             colors: [Colors.orange.shade600, Colors.deepOrange],
//           )
//               : const LinearGradient(
//             colors: [Colors.blueAccent, Colors.blue],
//           ),
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             BoxShadow(
//               color: (widget.isScanning ? Colors.orange : Colors.blueAccent)
//                   .withOpacity(0.4),
//               blurRadius: 15,
//               offset: const Offset(0, 6),
//             ),
//           ],
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             AnimatedBuilder(
//               animation: _rotationController,
//               builder: (context, child) {
//                 return Transform.rotate(
//                   angle:
//                   widget.isScanning ? _rotationController.value * 2 * pi : 0,
//                   child: Icon(
//                     widget.isScanning
//                         ? Icons.stop_circle
//                         : Icons.bluetooth_searching,
//                     color: Colors.white,
//                     size: 26,
//                   ),
//                 );
//               },
//             ),
//             const SizedBox(width: 12),
//             Text(
//               widget.isScanning ? 'Stop Scanning' : 'Start Scan',
//               style: const TextStyle(
//                 color: Colors.white,
//                 fontSize: 16,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _DeviceCard extends StatefulWidget {
//   final String deviceName;
//   final String deviceId;
//   final int rssi;
//   final bool isDark;
//   final bool isConnecting;
//   final VoidCallback onConnect;
//
//   const _DeviceCard({
//     required this.deviceName,
//     required this.deviceId,
//     required this.rssi,
//     required this.isDark,
//     required this.isConnecting,
//     required this.onConnect,
//   });
//
//   @override
//   State<_DeviceCard> createState() => _DeviceCardState();
// }
//
// class _DeviceCardState extends State<_DeviceCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 300),
//     );
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   Color _getSignalColor(int rssi) {
//     if (rssi >= -50) return Colors.greenAccent;
//     if (rssi >= -70) return Colors.orangeAccent;
//     return Colors.redAccent;
//   }
//
//   int _getSignalStrength(int rssi) {
//     if (rssi >= -50) return 3;
//     if (rssi >= -70) return 2;
//     return 1;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg =
//     widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//     final signalColor = _getSignalColor(widget.rssi);
//     final signalStrength = _getSignalStrength(widget.rssi);
//
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: cardBg,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.blueAccent.withOpacity(0.08),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: widget.isConnecting ? null : widget.onConnect,
//           borderRadius: BorderRadius.circular(16),
//           child: Padding(
//             padding: const EdgeInsets.all(16),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: Colors.blueAccent.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(14),
//                   ),
//                   child: const Icon(
//                     Icons.bluetooth,
//                     color: Colors.blueAccent,
//                     size: 28,
//                   ),
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         widget.deviceName,
//                         style: TextStyle(
//                           color: textColor,
//                           fontWeight: FontWeight.bold,
//                           fontSize: 15,
//                         ),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         widget.deviceId,
//                         style: TextStyle(
//                           color: textColor.withOpacity(0.5),
//                           fontSize: 11,
//                         ),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                       const SizedBox(height: 6),
//                       Row(
//                         children: [
//                           // Signal Strength Indicator
//                           Row(
//                             children: List.generate(3, (index) {
//                               return Container(
//                                 width: 4,
//                                 height: 6 + (index * 4),
//                                 margin: const EdgeInsets.only(right: 2),
//                                 decoration: BoxDecoration(
//                                   color: index < signalStrength
//                                       ? signalColor
//                                       : Colors.grey.withOpacity(0.3),
//                                   borderRadius: BorderRadius.circular(2),
//                                 ),
//                               );
//                             }),
//                           ),
//                           const SizedBox(width: 6),
//                           Text(
//                             '${widget.rssi} dBm',
//                             style: TextStyle(
//                               color: signalColor,
//                               fontSize: 11,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Container(
//                   decoration: BoxDecoration(
//                     gradient: const LinearGradient(
//                       colors: [Colors.blueAccent, Colors.blue],
//                     ),
//                     borderRadius: BorderRadius.circular(12),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.blueAccent.withOpacity(0.3),
//                         blurRadius: 8,
//                         offset: const Offset(0, 3),
//                       ),
//                     ],
//                   ),
//                   child: Material(
//                     color: Colors.transparent,
//                     child: InkWell(
//                       onTap: widget.isConnecting ? null : widget.onConnect,
//                       borderRadius: BorderRadius.circular(12),
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 16,
//                           vertical: 10,
//                         ),
//                         child: Text(
//                           widget.isConnecting ? '...' : 'Connect',
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontWeight: FontWeight.w600,
//                             fontSize: 13,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// enum _ControlType {
//   ledOn,
//   ledOff,
// }
//
// class _ControlToggleCard extends StatefulWidget {
//   final String label;
//   final String status;
//   final IconData icon;
//   final bool isDark;
//   final _ControlType type;
//   final VoidCallback? onPressed;
//
//   const _ControlToggleCard({
//     required this.label,
//     required this.status,
//     required this.icon,
//     required this.isDark,
//     required this.type,
//     this.onPressed,
//   });
//
//   @override
//   State<_ControlToggleCard> createState() => _ControlToggleCardState();
// }
//
// class _ControlToggleCardState extends State<_ControlToggleCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   bool _isPressed = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 150),
//     );
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   void _handleTap() {
//     if (widget.onPressed == null) return;
//
//     setState(() => _isPressed = true);
//     _controller.forward().then((_) {
//       _controller.reverse();
//       Future.delayed(const Duration(milliseconds: 100), () {
//         if (mounted) setState(() => _isPressed = false);
//       });
//     });
//     widget.onPressed!();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg =
//     widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//     final isEnabled = widget.onPressed != null;
//
//     final Color accentColor =
//     widget.type == _ControlType.ledOn ? Colors.greenAccent : Colors.redAccent;
//
//     return GestureDetector(
//       onTap: _handleTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
//         decoration: BoxDecoration(
//           color: cardBg,
//           borderRadius: BorderRadius.circular(16),
//           boxShadow: [
//             if (_isPressed)
//               BoxShadow(
//                 color: accentColor.withOpacity(0.4),
//                 blurRadius: 20,
//                 spreadRadius: 2,
//               ),
//           ],
//           border: Border.all(
//             color: _isPressed
//                 ? accentColor.withOpacity(0.6)
//                 : (isEnabled
//                 ? accentColor.withOpacity(0.3)
//                 : Colors.transparent),
//             width: _isPressed ? 2 : 1.5,
//           ),
//         ),
//         child: Row(
//           children: [
//             AnimatedContainer(
//               duration: const Duration(milliseconds: 200),
//               padding: const EdgeInsets.all(10),
//               decoration: BoxDecoration(
//                 color: accentColor.withOpacity(_isPressed ? 0.3 : 0.15),
//                 borderRadius: BorderRadius.circular(12),
//                 boxShadow: _isPressed
//                     ? [
//                   BoxShadow(
//                     color: accentColor.withOpacity(0.5),
//                     blurRadius: 12,
//                     spreadRadius: 2,
//                   ),
//                 ]
//                     : null,
//               ),
//               child: Icon(
//                 widget.icon,
//                 color: accentColor,
//                 size: 24,
//               ),
//             ),
//             const SizedBox(width: 14),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     widget.label,
//                     style: TextStyle(
//                       color: textColor,
//                       fontWeight: FontWeight.w700,
//                       fontSize: 15,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     widget.status,
//                     style: TextStyle(
//                       color: textColor.withOpacity(0.5),
//                       fontSize: 12,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: isEnabled
//                     ? accentColor.withOpacity(0.2)
//                     : Colors.grey.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Icon(
//                 Icons.touch_app,
//                 color: isEnabled ? accentColor : Colors.grey,
//                 size: 20,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _CharacteristicButton extends StatelessWidget {
//   final IconData icon;
//   final Color color;
//   final VoidCallback onTap;
//   final String tooltip;
//
//   const _CharacteristicButton({
//     required this.icon,
//     required this.color,
//     required this.onTap,
//     required this.tooltip,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Tooltip(
//       message: tooltip,
//       child: GestureDetector(
//         onTap: onTap,
//         child: Container(
//           margin: const EdgeInsets.only(left: 6),
//           padding: const EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: color.withOpacity(0.15),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Icon(
//             icon,
//             size: 16,
//             color: color,
//           ),
//         ),
//       ),
//     );
//   }
// }









import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';

class CompleteBluetoothScanner extends StatefulWidget {
  final bool isDark;

  const CompleteBluetoothScanner({
    super.key,
    this.isDark = true,
  });

  @override
  State<CompleteBluetoothScanner> createState() =>
      _CompleteBluetoothScannerState();
}

class _CompleteBluetoothScannerState extends State<CompleteBluetoothScanner> {
  final BLEService _bluetoothService = BLEService();

  // Data communication
  final TextEditingController _sendDataController = TextEditingController();

  StreamSubscription? _statusSubscription;
  StreamSubscription? _connectionSubscription;

  // Local state for auto-reconnect to ensure UI updates
  bool _autoReconnect = false;

  @override
  void initState() {
    super.initState();
    _bluetoothService.initialize();

    // Initialize local auto-reconnect state
    _autoReconnect = _bluetoothService.autoReconnect;

    // Listen to status updates
    _statusSubscription = _bluetoothService.statusStream.listen((status) {
      _showSnackBar(status);
    });

    // Listen to connection state changes to refresh UI
    _connectionSubscription =
        _bluetoothService.connectionStateStream.listen((state) {
          if (mounted) {
            setState(() {
              // Sync auto-reconnect state when connection changes
              _autoReconnect = _bluetoothService.autoReconnect;
            });
          }
        });
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _connectionSubscription?.cancel();
    _sendDataController.dispose();
    super.dispose();
  }

  // ============= AUTO-RECONNECT TOGGLE HANDLER =============
  void _onAutoReconnectToggle(bool value) {
    _bluetoothService.toggleAutoReconnect(value);
    if (mounted) {
      setState(() {
        _autoReconnect = value;
      });
    }
  }

  // ============= UI HELPERS =============
  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        // backgroundColor:
        // widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade700,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _getConnectionStateText(BluetoothConnectionState state) {
    switch (state) {
      case BluetoothConnectionState.connected:
        return 'Connected';
      case BluetoothConnectionState.disconnected:
        return 'Disconnected';
      case BluetoothConnectionState.connecting:
        return 'Connecting...';
      case BluetoothConnectionState.disconnecting:
        return 'Disconnecting...';
      default:
        return 'Unknown';
    }
  }

  Color _getConnectionColor(BluetoothConnectionState state) {
    switch (state) {
      case BluetoothConnectionState.connected:
        return Colors.green;
      case BluetoothConnectionState.disconnected:
        return Colors.red;
      case BluetoothConnectionState.connecting:
      case BluetoothConnectionState.disconnecting:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _formatUuid(String uuid) {
    if (uuid.length > 8) {
      return '${uuid.substring(0, 8)}...';
    }
    return uuid;
  }

  String _getCharacteristicProperties(BluetoothCharacteristic characteristic) {
    List<String> properties = [];
    if (characteristic.properties.read) properties.add('R');
    if (characteristic.properties.write) properties.add('W');
    if (characteristic.properties.writeWithoutResponse) properties.add('W-NR');
    if (characteristic.properties.notify) properties.add('N');
    if (characteristic.properties.indicate) properties.add('I');

    return properties.isEmpty ? 'None' : properties.join(' | ');
  }


  // Add this variable in _CompleteBluetoothScannerState class
  String _searchQuery = '';

// Add this method in _CompleteBluetoothScannerState class
  List<ScanResult> _filterScanResults(List<ScanResult> results) {
    if (_searchQuery.isEmpty) {
      return results;
    }

    return results.where((result) {
      final name = result.device.platformName.toLowerCase();
      final id = result.device.remoteId.str.toLowerCase();
      return name.contains(_searchQuery) || id.contains(_searchQuery);
    }).toList();
  }



  // ============= BUILD UI =============
  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;

    return Theme(
      data: isDark ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: Text(
            'BLE Controller',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: textColor),
          actions: [
            StreamBuilder<BluetoothConnectionState>(
              stream: _bluetoothService.connectionStateStream,
              initialData: _bluetoothService.connectionState,
              builder: (context, snapshot) {
                final isConnected =
                    snapshot.data == BluetoothConnectionState.connected;
                if (isConnected) {
                  return Container(
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.bluetooth_disabled,
                          color: Colors.redAccent),
                      onPressed: () => _bluetoothService.disconnectDevice(),
                      tooltip: 'Disconnect',
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: textColor),
              color: cardBg,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) async {
                if (value == 'clear_device') {
                  await _bluetoothService.clearSavedDevice();
                  if (mounted) setState(() {});
                } else if (value == 'refresh_services') {
                  await _bluetoothService.discoverServices();
                  if (mounted) setState(() {});
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'clear_device',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: textColor, size: 20),
                      const SizedBox(width: 12),
                      Text('Clear Saved Device',
                          style: TextStyle(color: textColor)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'refresh_services',
                  enabled: _bluetoothService.connectedDevice != null,
                  child: Row(
                    children: [
                      Icon(Icons.refresh, color: textColor, size: 20),
                      const SizedBox(width: 12),
                      Text('Refresh Services',
                          style: TextStyle(color: textColor)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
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
          child: SafeArea(
            child: Column(
              children: [
                // Connection Status Header
                _buildConnectionHeader(isDark, textColor, cardBg),

                // Main Content
                Expanded(
                  child: StreamBuilder<BluetoothConnectionState>(
                    stream: _bluetoothService.connectionStateStream,
                    initialData: _bluetoothService.connectionState,
                    builder: (context, snapshot) {
                      final isConnected =
                          snapshot.data == BluetoothConnectionState.connected;
                      return isConnected
                          ? _buildControlView(isDark, textColor, cardBg)
                          : _buildScanView(isDark, textColor, cardBg);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============= CONNECTION HEADER =============
  Widget _buildConnectionHeader(bool isDark, Color textColor, Color cardBg) {
    return StreamBuilder<BluetoothConnectionState>(
      stream: _bluetoothService.connectionStateStream,
      initialData: _bluetoothService.connectionState,
      builder: (context, snapshot) {
        final connectionState =
            snapshot.data ?? BluetoothConnectionState.disconnected;
        final isConnected =
            connectionState == BluetoothConnectionState.connected;

        String connectionLabel;
        Color connectionColor;
        IconData connectionIcon;

        switch (connectionState) {
          case BluetoothConnectionState.connected:
            connectionLabel = "BLE Connected";
            connectionColor =
            isDark ? Colors.greenAccent : Colors.green.shade900;
            connectionIcon = Icons.bluetooth_connected;
            break;
          case BluetoothConnectionState.connecting:
            connectionLabel = "Connecting...";
            connectionColor =
            isDark ? Colors.orangeAccent : Colors.orange.shade900;
            connectionIcon = Icons.bluetooth_searching;
            break;
          case BluetoothConnectionState.disconnecting:
            connectionLabel = "Disconnecting...";
            connectionColor =
            isDark ? Colors.orangeAccent : Colors.orange.shade900;
            connectionIcon = Icons.bluetooth_disabled;
            break;
          default:
            connectionLabel = "Disconnected";
            connectionColor = isDark ? Colors.redAccent : Colors.red.shade900;
            connectionIcon = Icons.bluetooth_disabled;
        }

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              if (isConnected)
                BoxShadow(
                  color: Colors.greenAccent.withOpacity(0.2),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
            ],
            border: Border.all(
              color: isConnected
                  ? Colors.greenAccent.withOpacity(0.4)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _AnimatedBluetoothIcon(
                    isConnected: isConnected,
                    connectionIcon: connectionIcon,
                    isDark: isDark,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _bluetoothService.connectedDevice?.platformName ??
                              'No Device',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getConnectionStateText(connectionState),
                          style: TextStyle(
                            color: textColor.withOpacity(0.6),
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
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(connectionIcon, color: Colors.white, size: 14),
                        const SizedBox(width: 5),
                        Text(
                          connectionLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ============= FIXED AUTO-RECONNECT TOGGLE =============
              _AutoReconnectToggle(
                isDark: isDark,
                textColor: textColor,
                isEnabled: _autoReconnect,
                onChanged: _onAutoReconnectToggle,
              ),
            ],
          ),
        );
      },
    );
  }

  // ============= SCAN VIEW =============
  // Widget _buildScanView(bool isDark, Color textColor, Color cardBg) {
  //   return Column(
  //     children: [
  //       // Scan Button
  //       Padding(
  //         padding: const EdgeInsets.symmetric(horizontal: 16.0),
  //         child: StreamBuilder<bool>(
  //           stream: _bluetoothService.scanStateStream,
  //           initialData: _bluetoothService.isScanning,
  //           builder: (context, snapshot) {
  //             final isScanning = snapshot.data ?? false;
  //
  //             return _ScanButton(
  //               isScanning: isScanning,
  //               isDark: isDark,
  //               onPressed: isScanning
  //                   ? () => _bluetoothService.stopScan()
  //                   : () => _bluetoothService.startScan(),
  //             );
  //           },
  //         ),
  //       ),
  //
  //       const SizedBox(height: 16),
  //
  //       // Section Header
  //       Padding(
  //         padding: const EdgeInsets.symmetric(horizontal: 16.0),
  //         child: Row(
  //           children: [
  //             Text(
  //               'Discovered Devices',
  //               style: TextStyle(
  //                 color: textColor,
  //                 fontWeight: FontWeight.bold,
  //                 fontSize: 15,
  //               ),
  //             ),
  //             const Spacer(),
  //             StreamBuilder<List<ScanResult>>(
  //               stream: _bluetoothService.scanResultsStream,
  //               initialData: _bluetoothService.scanResults,
  //               builder: (context, snapshot) {
  //                 final count = snapshot.data?.length ?? 0;
  //                 return Container(
  //                   padding:
  //                   const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  //                   decoration: BoxDecoration(
  //                     color: isDark
  //                         ? Colors.blueAccent.withOpacity(0.2)
  //                         : Colors.blue.withOpacity(0.1),
  //                     borderRadius: BorderRadius.circular(12),
  //                   ),
  //                   child: Text(
  //                     '$count found',
  //                     style: const TextStyle(
  //                       color: Colors.blueAccent,
  //                       fontSize: 12,
  //                       fontWeight: FontWeight.w500,
  //                     ),
  //                   ),
  //                 );
  //               },
  //             ),
  //           ],
  //         ),
  //       ),
  //
  //       const SizedBox(height: 12),
  //
  //       // Device List
  //       Expanded(
  //         child: StreamBuilder<List<ScanResult>>(
  //           stream: _bluetoothService.scanResultsStream,
  //           initialData: _bluetoothService.scanResults,
  //           builder: (context, snapshot) {
  //             final scanResults = snapshot.data ?? [];
  //             return _buildDeviceList(scanResults, isDark, textColor, cardBg);
  //           },
  //         ),
  //       ),
  //     ],
  //   );
  // }


  // ============= SCAN VIEW =============
  Widget _buildScanView(bool isDark, Color textColor, Color cardBg) {
    return Column(
      children: [
        // Scan Button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: StreamBuilder<bool>(
            stream: _bluetoothService.scanStateStream,
            initialData: _bluetoothService.isScanning,
            builder: (context, snapshot) {
              final isScanning = snapshot.data ?? false;

              return _ScanButton(
                isScanning: isScanning,
                isDark: isDark,
                onPressed: isScanning
                    ? () => _bluetoothService.stopScan()
                    : () => _bluetoothService.startScan(),
              );
            },
          ),
        ),

        const SizedBox(height: 16),

        // Search Field + Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search TextField
              _SearchField(
                isDark: isDark,
                textColor: textColor,
                onSearchChanged: (query) {
                  setState(() {
                    _searchQuery = query.toLowerCase().trim();
                  });
                },
              ),

              const SizedBox(height: 16),

              // Section Header
              Row(
                children: [
                  Text(
                    'Discovered Devices',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const Spacer(),
                  StreamBuilder<List<ScanResult>>(
                    stream: _bluetoothService.scanResultsStream,
                    initialData: _bluetoothService.scanResults,
                    builder: (context, snapshot) {
                      final count = snapshot.data?.length ?? 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.blueAccent.withOpacity(0.2)
                              : Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$count found',
                          style: const TextStyle(
                            color: Colors.blueAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Device List (with search filter)
        Expanded(
          child: StreamBuilder<List<ScanResult>>(
            stream: _bluetoothService.scanResultsStream,
            initialData: _bluetoothService.scanResults,
            builder: (context, snapshot) {
              final scanResults = snapshot.data ?? [];
              final filteredResults = _filterScanResults(scanResults);
              return _buildDeviceList(
                  filteredResults, isDark, textColor, cardBg);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDeviceList(
      List<ScanResult> scanResults,
      bool isDark,
      Color textColor,
      Color cardBg,
      ) {
    return StreamBuilder<bool>(
      stream: _bluetoothService.scanStateStream,
      initialData: _bluetoothService.isScanning,
      builder: (context, snapshot) {
        final isScanning = snapshot.data ?? false;

        // ================= EMPTY STATE =================
        if (scanResults.isEmpty) {
          return LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.only(
                  top: 24,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _PulsingBluetoothIcon(
                          isScanning: isScanning,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          isScanning
                              ? 'Scanning for devices...'
                              : 'No devices found',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: textColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isScanning
                              ? 'Looking for nearby BLE devices'
                              : 'Try a different search or start scanning',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: textColor.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }

        // ================= DEVICE LIST =================
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: scanResults.length,
          itemBuilder: (context, index) {
            final result = scanResults[index];
            final device = result.device;
            final rssi = result.rssi;

            final deviceName = device.platformName.isNotEmpty
                ? device.platformName
                : 'Unknown Device';

            return _DeviceCard(
              deviceName: deviceName,
              deviceId: device.remoteId.str,
              rssi: rssi,
              isDark: isDark,
              isConnecting: _bluetoothService.isConnecting,
              onConnect: () =>
                  _bluetoothService.connectToDevice(device),
            );
          },
        );
      },
    );
  }
  // Widget _buildDeviceList(
  //     List<ScanResult> scanResults, bool isDark, Color textColor, Color cardBg) {
  //   if (scanResults.isEmpty) {
  //     return StreamBuilder<bool>(
  //       stream: _bluetoothService.scanStateStream,
  //       initialData: _bluetoothService.isScanning,
  //       builder: (context, snapshot) {
  //         final isScanning = snapshot.data ?? false;
  //
  //         return Center(
  //           child: Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               _PulsingBluetoothIcon(isScanning: isScanning, isDark: isDark),
  //               const SizedBox(height: 24),
  //               Text(
  //                 isScanning ? 'Scanning for devices...' : 'No devices found',
  //                 textAlign: TextAlign.center,
  //                 style: TextStyle(
  //                   fontSize: 16,
  //                   color: textColor,
  //                   fontWeight: FontWeight.w500,
  //                 ),
  //               ),
  //               const SizedBox(height: 8),
  //               Text(
  //                 isScanning
  //                     ? 'Looking for nearby BLE devices'
  //                     : 'Tap "Start Scan" to begin',
  //                 textAlign: TextAlign.center,
  //                 style: TextStyle(
  //                   fontSize: 13,
  //                   color: textColor.withOpacity(0.5),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         );
  //       },
  //     );
  //   }
  //
  //   return ListView.builder(
  //     padding: const EdgeInsets.symmetric(horizontal: 16),
  //     itemCount: scanResults.length,
  //     itemBuilder: (context, index) {
  //       final result = scanResults[index];
  //       final device = result.device;
  //       final rssi = result.rssi;
  //       final deviceName = device.platformName.isNotEmpty
  //           ? device.platformName
  //           : 'Unknown Device';
  //
  //       return _DeviceCard(
  //         deviceName: deviceName,
  //         deviceId: device.remoteId.str,
  //         rssi: rssi,
  //         isDark: isDark,
  //         isConnecting: _bluetoothService.isConnecting,
  //         onConnect: () => _bluetoothService.connectToDevice(device),
  //       );
  //     },
  //   );
  // }

  // ============= CONTROL VIEW =============
  Widget _buildControlView(bool isDark, Color textColor, Color cardBg) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Section Header
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                'LED Control',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),

            // LED Control Card
            _ControlToggleCard(
              label: 'LED ON',
              status: 'Send command: 1',
              icon: Icons.lightbulb,
              isDark: isDark,
              type: _ControlType.ledOn,
              onPressed: _bluetoothService.selectedCharacteristic != null
                  ? () => _bluetoothService.sendData('1')
                  : null,
            ),

            const SizedBox(height: 12),

            _ControlToggleCard(
              label: 'LED OFF',
              status: 'Send command: 0',
              icon: Icons.lightbulb_outline,
              isDark: isDark,
              type: _ControlType.ledOff,
              onPressed: _bluetoothService.selectedCharacteristic != null
                  ? () => _bluetoothService.sendData('0')
                  : null,
            ),

            const SizedBox(height: 24),

            // Custom Data Section
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                'Custom Data',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),

            // Custom Data Send Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.blueAccent.withOpacity(0.2)
                      : Colors.blue.withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.send,
                          color: Colors.blueAccent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Send Custom Data',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _sendDataController,
                          style: TextStyle(color: textColor),
                          decoration: InputDecoration(
                            hintText: 'Enter data to send',
                            hintStyle: TextStyle(
                              color: textColor.withOpacity(0.4),
                            ),
                            filled: true,
                            fillColor: isDark
                                ? Colors.blueGrey.withOpacity(0.2)
                                : Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.blueAccent, Colors.blue],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blueAccent.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap:
                            _bluetoothService.selectedCharacteristic != null
                                ? () {
                              final data = _sendDataController.text;
                              if (data.isNotEmpty) {
                                _bluetoothService.sendData(data);
                                _sendDataController.clear();
                              }
                            }
                                : null,
                            borderRadius: BorderRadius.circular(12),
                            child: const Padding(
                              padding: EdgeInsets.all(14),
                              child: Icon(
                                Icons.send,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Communication Log Section
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                children: [
                  Text(
                    'Communication Log',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      setState(() {});
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.redAccent.withOpacity(0.2)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.clear_all,
                            color: Colors.redAccent,
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Clear',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Log Container
            Container(
              height: 180,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.blueGrey.withOpacity(0.3)
                      : Colors.grey.withOpacity(0.3),
                ),
              ),
              child: SingleChildScrollView(
                reverse: true,
                child: Text(
                  _bluetoothService.receivedData.isEmpty
                      ? 'No data received yet...'
                      : _bluetoothService.receivedData,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: _bluetoothService.receivedData.isEmpty
                        ? textColor.withOpacity(0.4)
                        : textColor.withOpacity(0.8),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Services Section
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                'Services & Characteristics',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),

            // Services List
            StreamBuilder<List<BluetoothService>>(
              stream: _bluetoothService.servicesStream,
              initialData: _bluetoothService.services,
              builder: (context, snapshot) {
                return _buildServicesList(
                  snapshot.data ?? [],
                  isDark,
                  textColor,
                  cardBg,
                );
              },
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildServicesList(
      List<BluetoothService> services,
      bool isDark,
      Color textColor,
      Color cardBg,
      ) {
    if (services.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.device_hub,
                size: 40,
                color: textColor.withOpacity(0.3),
              ),
              const SizedBox(height: 12),
              Text(
                'No services discovered',
                style: TextStyle(
                  color: textColor.withOpacity(0.5),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: services.map((service) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.blueGrey.withOpacity(0.3)
                  : Colors.grey.withOpacity(0.2),
            ),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
            ),
            child: ExpansionTile(
              tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purpleAccent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.developer_board,
                  color: Colors.purpleAccent,
                  size: 20,
                ),
              ),
              title: Text(
                'Service',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                _formatUuid(service.uuid.toString()),
                style: TextStyle(
                  color: textColor.withOpacity(0.5),
                  fontSize: 11,
                ),
              ),
              iconColor: textColor.withOpacity(0.5),
              collapsedIconColor: textColor.withOpacity(0.5),
              children: service.characteristics.map((characteristic) {
                final isSelected =
                    _bluetoothService.selectedCharacteristic?.uuid ==
                        characteristic.uuid;

                return Container(
                  margin:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.greenAccent.withOpacity(0.15)
                        : (isDark
                        ? Colors.blueGrey.withOpacity(0.15)
                        : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected
                        ? Border.all(
                      color: Colors.greenAccent.withOpacity(0.5),
                      width: 1.5,
                    )
                        : null,
                  ),
                  child: ListTile(
                    dense: true,
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    title: Text(
                      _formatUuid(characteristic.uuid.toString()),
                      style: TextStyle(
                        color: textColor,
                        fontSize: 12,
                        fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      _getCharacteristicProperties(characteristic),
                      style: TextStyle(
                        color: textColor.withOpacity(0.5),
                        fontSize: 10,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (characteristic.properties.read)
                          _CharacteristicButton(
                            icon: Icons.download,
                            color: Colors.blueAccent,
                            onTap: () => _bluetoothService
                                .readCharacteristic(characteristic),
                            tooltip: 'Read',
                          ),
                        if (characteristic.properties.notify ||
                            characteristic.properties.indicate)
                          _CharacteristicButton(
                            icon: isSelected
                                ? Icons.notifications_active
                                : Icons.notifications,
                            color: Colors.orangeAccent,
                            onTap: () => _bluetoothService
                                .subscribeToCharacteristic(characteristic),
                            tooltip: 'Subscribe',
                          ),
                        if (characteristic.properties.write ||
                            characteristic.properties.writeWithoutResponse)
                          _CharacteristicButton(
                            icon: isSelected ? Icons.check_circle : Icons.edit,
                            color: isSelected
                                ? Colors.greenAccent
                                : Colors.purpleAccent,
                            onTap: () {
                              _bluetoothService
                                  .selectCharacteristic(characteristic);
                              setState(() {}); // Refresh UI after selection
                              _showSnackBar(
                                  'Characteristic selected for writing');
                            },
                            tooltip: 'Select for Write',
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ============= AUTO-RECONNECT TOGGLE WIDGET =============
class _AutoReconnectToggle extends StatefulWidget {
  final bool isDark;
  final Color textColor;
  final bool isEnabled;
  final ValueChanged<bool> onChanged;

  const _AutoReconnectToggle({
    required this.isDark,
    required this.textColor,
    required this.isEnabled,
    required this.onChanged,
  });

  @override
  State<_AutoReconnectToggle> createState() => _AutoReconnectToggleState();
}

class _AutoReconnectToggleState extends State<_AutoReconnectToggle>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    if (widget.isEnabled) {
      _animationController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant _AutoReconnectToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isEnabled != oldWidget.isEnabled) {
      if (widget.isEnabled) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: widget.isDark
                ? Colors.blueGrey.withOpacity(0.2)
                : Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.isEnabled
                  ? Colors.blueAccent.withOpacity(0.4 + (_glowAnimation.value * 0.3))
                  : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: widget.isEnabled
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.15 * _glowAnimation.value),
                blurRadius: 10 + (_glowAnimation.value * 5),
                spreadRadius: 1,
              ),
            ]
                : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: widget.isEnabled
                      ? Colors.blueAccent.withOpacity(0.2)
                      : Colors.grey.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.autorenew,
                  color: widget.isEnabled
                      ? Colors.blueAccent
                      : widget.textColor.withOpacity(0.5),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Auto-Reconnect',
                      style: TextStyle(
                        color: widget.textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        widget.isEnabled ? 'Enabled' : 'Disabled',
                        key: ValueKey(widget.isEnabled),
                        style: TextStyle(
                          color: widget.isEnabled
                              ? Colors.blueAccent
                              : widget.textColor.withOpacity(0.4),
                          fontSize: 11,
                          fontWeight: widget.isEnabled
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: widget.isEnabled,
                onChanged: widget.onChanged,
                activeColor: Colors.blueAccent,
                activeTrackColor: Colors.blueAccent.withOpacity(0.4),
                inactiveThumbColor: Colors.blueGrey,
                inactiveTrackColor: Colors.grey.shade600.withOpacity(0.5),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============= CUSTOM WIDGETS =============

class _AnimatedBluetoothIcon extends StatefulWidget {
  final bool isConnected;
  final IconData connectionIcon;
  final bool isDark;

  const _AnimatedBluetoothIcon({
    required this.isConnected,
    required this.connectionIcon,
    required this.isDark,
  });

  @override
  State<_AnimatedBluetoothIcon> createState() => _AnimatedBluetoothIconState();
}

class _AnimatedBluetoothIconState extends State<_AnimatedBluetoothIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (widget.isConnected) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedBluetoothIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isConnected != oldWidget.isConnected) {
      if (widget.isConnected) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: widget.isConnected
                ? Colors.greenAccent.withOpacity(0.2)
                : Colors.blueGrey.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            boxShadow: widget.isConnected
                ? [
              BoxShadow(
                color: Colors.greenAccent
                    .withOpacity(0.3 + (_controller.value * 0.2)),
                blurRadius: 12 + (_controller.value * 8),
                spreadRadius: 1,
              ),
            ]
                : null,
          ),
          child: Icon(
            widget.connectionIcon,
            color: widget.isConnected ? Colors.greenAccent : Colors.blueGrey,
            size: 26,
          ),
        );
      },
    );
  }
}

class _PulsingBluetoothIcon extends StatefulWidget {
  final bool isScanning;
  final bool isDark;

  const _PulsingBluetoothIcon({
    required this.isScanning,
    required this.isDark,
  });

  @override
  State<_PulsingBluetoothIcon> createState() => _PulsingBluetoothIconState();
}

class _PulsingBluetoothIconState extends State<_PulsingBluetoothIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (widget.isScanning) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _PulsingBluetoothIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning != oldWidget.isScanning) {
      if (widget.isScanning) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: widget.isScanning
                ? Colors.blueAccent
                .withOpacity(0.1 + (_controller.value * 0.1))
                : Colors.blueGrey.withOpacity(0.1),
            shape: BoxShape.circle,
            boxShadow: widget.isScanning
                ? [
              BoxShadow(
                color: Colors.blueAccent
                    .withOpacity(0.2 + (_controller.value * 0.2)),
                blurRadius: 20 + (_controller.value * 15),
                spreadRadius: 5 + (_controller.value * 10),
              ),
            ]
                : null,
          ),
          child: Icon(
            Icons.bluetooth_searching,
            size: 60,
            color: widget.isScanning
                ? Colors.blueAccent
                : Colors.blueGrey.withOpacity(0.5),
          ),
        );
      },
    );
  }
}

class _ScanButton extends StatefulWidget {
  final bool isScanning;
  final bool isDark;
  final VoidCallback onPressed;

  const _ScanButton({
    required this.isScanning,
    required this.isDark,
    required this.onPressed,
  });

  @override
  State<_ScanButton> createState() => _ScanButtonState();
}

class _ScanButtonState extends State<_ScanButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (widget.isScanning) {
      _rotationController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _ScanButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning != oldWidget.isScanning) {
      if (widget.isScanning) {
        _rotationController.repeat();
      } else {
        _rotationController.stop();
        _rotationController.reset();
      }
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          gradient: widget.isScanning
              ? LinearGradient(
            colors: [Colors.orange.shade600, Colors.deepOrange],
          )
              : const LinearGradient(
            colors: [Colors.blueAccent, Colors.blue],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: (widget.isScanning ? Colors.orange : Colors.blueAccent)
                  .withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _rotationController,
              builder: (context, child) {
                return Transform.rotate(
                  angle:
                  widget.isScanning ? _rotationController.value * 2 * pi : 0,
                  child: Icon(
                    widget.isScanning
                        ? Icons.stop_circle
                        : Icons.bluetooth_searching,
                    color: Colors.white,
                    size: 26,
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            Text(
              widget.isScanning ? 'Stop Scanning' : 'Start Scan',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceCard extends StatefulWidget {
  final String deviceName;
  final String deviceId;
  final int rssi;
  final bool isDark;
  final bool isConnecting;
  final VoidCallback onConnect;

  const _DeviceCard({
    required this.deviceName,
    required this.deviceId,
    required this.rssi,
    required this.isDark,
    required this.isConnecting,
    required this.onConnect,
  });

  @override
  State<_DeviceCard> createState() => _DeviceCardState();
}

class _DeviceCardState extends State<_DeviceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getSignalColor(int rssi) {
    if (rssi >= -50) return Colors.greenAccent;
    if (rssi >= -70) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  int _getSignalStrength(int rssi) {
    if (rssi >= -50) return 3;
    if (rssi >= -70) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
    widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final signalColor = _getSignalColor(widget.rssi);
    final signalStrength = _getSignalStrength(widget.rssi);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.isConnecting ? null : widget.onConnect,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.bluetooth,
                    color: Colors.blueAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.deviceName,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.deviceId,
                        style: TextStyle(
                          color: textColor.withOpacity(0.5),
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Signal Strength Indicator
                          Row(
                            children: List.generate(3, (index) {
                              return Container(
                                width: 4,
                                height: 6 + (index * 4),
                                margin: const EdgeInsets.only(right: 2),
                                decoration: BoxDecoration(
                                  color: index < signalStrength
                                      ? signalColor
                                      : Colors.grey.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${widget.rssi} dBm',
                            style: TextStyle(
                              color: signalColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.blueAccent, Colors.blue],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blueAccent.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: widget.isConnecting ? null : widget.onConnect,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Text(
                          widget.isConnecting ? '...' : 'Connect',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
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
}

enum _ControlType {
  ledOn,
  ledOff,
}

class _ControlToggleCard extends StatefulWidget {
  final String label;
  final String status;
  final IconData icon;
  final bool isDark;
  final _ControlType type;
  final VoidCallback? onPressed;

  const _ControlToggleCard({
    required this.label,
    required this.status,
    required this.icon,
    required this.isDark,
    required this.type,
    this.onPressed,
  });

  @override
  State<_ControlToggleCard> createState() => _ControlToggleCardState();
}

class _ControlToggleCardState extends State<_ControlToggleCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.onPressed == null) return;

    setState(() => _isPressed = true);
    _controller.forward().then((_) {
      _controller.reverse();
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) setState(() => _isPressed = false);
      });
    });
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
    widget.isDark ? const Color(0xFF172F48) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final isEnabled = widget.onPressed != null;

    final Color accentColor =
    widget.type == _ControlType.ledOn ? Colors.greenAccent : Colors.redAccent;

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (_isPressed)
              BoxShadow(
                color: accentColor.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 2,
              ),
          ],
          border: Border.all(
            color: _isPressed
                ? accentColor.withOpacity(0.6)
                : (isEnabled
                ? accentColor.withOpacity(0.3)
                : Colors.transparent),
            width: _isPressed ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(_isPressed ? 0.3 : 0.15),
                borderRadius: BorderRadius.circular(12),
                boxShadow: _isPressed
                    ? [
                  BoxShadow(
                    color: accentColor.withOpacity(0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
                    : null,
              ),
              child: Icon(
                widget.icon,
                color: accentColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.status,
                    style: TextStyle(
                      color: textColor.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isEnabled
                    ? accentColor.withOpacity(0.2)
                    : Colors.grey.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.touch_app,
                color: isEnabled ? accentColor : Colors.grey,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CharacteristicButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String tooltip;

  const _CharacteristicButton({
    required this.icon,
    required this.color,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(left: 6),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 16,
            color: color,
          ),
        ),
      ),
    );
  }
}

// ============= SEARCH FIELD WIDGET =============
class _SearchField extends StatelessWidget {
  final bool isDark;
  final Color textColor;
  final ValueChanged<String> onSearchChanged;

  const _SearchField({
    required this.isDark,
    required this.textColor,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF172F48) : Colors.blue.shade50;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.blueAccent.withOpacity(0.2)
              : Colors.blue.withOpacity(0.2),
        ),
      ),
      child: TextField(
        onChanged: onSearchChanged,
        style: TextStyle(color: textColor),
        decoration: InputDecoration(
          hintText: 'Search devices by name or ID...',
          hintStyle: TextStyle(
            color: textColor.withOpacity(0.5),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: textColor.withOpacity(0.6),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              Icons.clear,
              color: textColor.withOpacity(0.6),
            ),
            onPressed: () => onSearchChanged(''), // Clear search
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}