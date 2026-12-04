




// lib/services/ble_service.dart  (updated)

//

// Changes from original:

//  • All sensor ValueNotifiers REMOVED — live in SeatDataService.

//  • _handleIncomingBleJson and _handleRawSeatHeightPayload now call

//    SeatDataService.instance.dispatch(topic, value, fromBle: true)

//  • _canUseBleAsSource check moved into SeatDataService.dispatch() so the

//    gate is enforced in one place.

//  • setMqttConnectionListenable() still exists for MQTT-gate wiring, but

//    also registers the same notifier on SeatDataService so both services

//    share the same gate logic.

// import 'dart:convert';
//
// import 'dart:async';
//
// import 'package:flutter/foundation.dart';
//
// import 'package:flutter_blue_plus/flutter_blue_plus.dart';
//
// import 'package:permission_handler/permission_handler.dart';
//
// import 'package:shared_preferences/shared_preferences.dart';
//
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:smart_seat_solutions/Services/seatDataService.dart';
//
// import 'package:smart_seat_solutions/services/offline_queue_service.dart';
//
// import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_log_service.dart';
//
//
//
// typedef MqttPublishCallback = Future<void> Function(String topic, String message);
//
// class BLEService {
//
//   static final BLEService _instance = BLEService._internal();
//
//   factory BLEService() => _instance;
//
//   BLEService._internal();
//
//   // ── MQTT gating ────────────────────────────────────────────────────────────
//
//   void setMqttConnectionListenable(ValueListenable<bool> notifier) {
//
//     // Register on SeatDataService so the gate is centralised there.
//
//     SeatDataService.instance.setMqttConnectionNotifier(notifier);
//
//   }
//
//   // ── Offline queue ──────────────────────────────────────────────────────────
//
//   final OfflineQueueService _offlineQueue = OfflineQueueService();
//
//   final FlutterSecureStorage _store = const FlutterSecureStorage();
//
//   Future<String?> _currentUserId() async {
//
//     try {
//
//       final fromSecure = await _store.read(key: 'app:last_user_id');
//
//       if (fromSecure != null && fromSecure.isNotEmpty) return fromSecure;
//
//     } catch (_) {}
//
//     final prefs = await SharedPreferences.getInstance();
//
//     return prefs.getInt('userId')?.toString();
//
//   }
//
//   Future<void> _logCommandOffline({required Map<String, dynamic> commandPayload}) async {
//
//     final deviceId = _connectedDevice?.remoteId.str ?? 'unknown';
//
//     await BleLogService.instance.logCommand(
//
//       commandPayload: commandPayload,
//
//       deviceId: deviceId,
//
//     );
//
//     debugPrint('[BLE] Offline log: ${commandPayload['topic']} = ${commandPayload['value']}');
//
//   }
//
//   Future<void> sendCommand({
//
//     required String topic,
//
//     required dynamic value,
//
//     MqttPublishCallback? mqttPublish,
//
//   }) async {
//
//     final userId    = await _currentUserId();
//
//     final timestamp = DateTime.now().toUtc().toIso8601String();
//
//     final commandPayload = {
//
//       'userId': userId != null ? int.tryParse(userId) ?? userId : null,
//
//       'topic': topic,
//
//       'value': value,
//
//       'timestamp': timestamp,
//
//     };
//
//     // Physical BLE send
//
//     if (_selectedCharacteristic != null) {
//
//       await sendData(jsonEncode(commandPayload));
//
//     }
//
//     // MQTT or offline
//
//     final mqttConnected = SeatDataService.instance.mqttConnected;
//
//     if (mqttConnected && mqttPublish != null) {
//
//       try {
//
//         await mqttPublish(topic, jsonEncode(commandPayload));
//
//         debugPrint('[BLE] Command published via MQTT: $topic=$value');
//
//       } catch (e) {
//
//         debugPrint('[BLE] MQTT publish failed, logging offline: $e');
//
//         await _logCommandOffline(commandPayload: commandPayload);
//
//       }
//
//     } else {
//
//       debugPrint('[BLE] MQTT offline — logging: $topic=$value');
//
//       await _logCommandOffline(commandPayload: commandPayload);
//
//     }
//
//   }
//
//   // ── Scanning state ─────────────────────────────────────────────────────────
//
//   bool _isScanning = false;
//
//   bool _isConnecting = false;
//
//   List<ScanResult> _scanResults = [];
//
//   BluetoothDevice? _connectedDevice;
//
//   BluetoothConnectionState _connectionState = BluetoothConnectionState.disconnected;
//
//   List<BluetoothService> _services = [];
//
//   BluetoothCharacteristic? _selectedCharacteristic;
//
//   String _receivedData = '';
//
//   bool _isConnected = false;
//
//   bool _isDisposed = false;
//
//   bool _autoReconnect = true;
//
//   int _reconnectAttempts = 0;
//
//   static const int _maxReconnectAttempts = 5;
//
//   Timer? _reconnectTimer;
//
//   static const String _prefDeviceMacKey      = 'last_connected_device_mac';
//
//   static const String _prefDeviceNameKey     = 'last_connected_device_name';
//
//   static const String _prefAutoReconnectKey  = 'auto_reconnect_enabled';
//
//   static const String _nusServiceUuid = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
//
//   static const String _nusRxCharUuid  = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
//
//   static const String _nusTxCharUuid  = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';
//
//   StreamSubscription<List<ScanResult>>? _scanSubscription;
//
//   StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
//
//   StreamSubscription<List<int>>? _characteristicSubscription;
//
//   final StreamController<String>                         _statusController          = StreamController<String>.broadcast();
//
//   final StreamController<bool>                           _scanStateController       = StreamController<bool>.broadcast();
//
//   final StreamController<List<ScanResult>>               _scanResultsController     = StreamController<List<ScanResult>>.broadcast();
//
//   final StreamController<BluetoothConnectionState>       _connectionStateController = StreamController<BluetoothConnectionState>.broadcast();
//
//   final StreamController<List<BluetoothService>>         _servicesController        = StreamController<List<BluetoothService>>.broadcast();
//
//   Stream<String>                         get statusStream          => _statusController.stream;
//
//   Stream<bool>                           get scanStateStream       => _scanStateController.stream;
//
//   Stream<List<ScanResult>>               get scanResultsStream     => _scanResultsController.stream;
//
//   Stream<BluetoothConnectionState>       get connectionStateStream => _connectionStateController.stream;
//
//   Stream<List<BluetoothService>>         get servicesStream        => _servicesController.stream;
//
//   // ── Lifecycle ──────────────────────────────────────────────────────────────
//
//   Future<void> initialize() async {
//
//     await _checkBluetoothState();
//
//     await _loadPreferences();
//
//     if (_autoReconnect) await _attemptAutoReconnect();
//
//   }
//
//   void dispose() {
//
//     _isDisposed = true;
//
//     _reconnectTimer?.cancel();
//
//     _scanSubscription?.cancel();
//
//     _connectionSubscription?.cancel();
//
//     _characteristicSubscription?.cancel();
//
//     FlutterBluePlus.stopScan();
//
//     for (final ctrl in [
//
//       _statusController, _scanStateController, _scanResultsController,
//
//       _connectionStateController, _servicesController,
//
//     ]) {
//
//       if (!ctrl.isClosed) ctrl.close();
//
//     }
//
//   }
//
//   // ── Status helpers ─────────────────────────────────────────────────────────
//
//   void _addStatus(String status) {
//
//     if (!_isDisposed && !_statusController.isClosed) {
//
//       _statusController.add(status);
//
//       debugPrint('[BLE] $status');
//
//     }
//
//   }
//
//   void _updateScanState(bool s)                        { _isScanning = s;   if (!_scanStateController.isClosed)       _scanStateController.add(s); }
//
//   void _updateScanResults(List<ScanResult> r)          { _scanResults = r;  if (!_scanResultsController.isClosed)     _scanResultsController.add(r); }
//
//   void _updateConnectionState(BluetoothConnectionState s) { _connectionState = s; if (!_connectionStateController.isClosed) _connectionStateController.add(s); }
//
//   void _updateServices(List<BluetoothService> s)       { _services = s;     if (!_servicesController.isClosed)        _servicesController.add(s); }
//
//   // ── Preferences ────────────────────────────────────────────────────────────
//
//   Future<void> _loadPreferences() async {
//
//     try {
//
//       final prefs = await SharedPreferences.getInstance();
//
//       _autoReconnect = prefs.getBool(_prefAutoReconnectKey) ?? true;
//
//     } catch (e) { _addStatus('Error loading preferences: $e'); }
//
//   }
//
//   Future<void> _saveDeviceInfo(String mac, String name) async {
//
//     try {
//
//       final prefs = await SharedPreferences.getInstance();
//
//       await prefs.setString(_prefDeviceMacKey, mac);
//
//       await prefs.setString(_prefDeviceNameKey, name);
//
//     } catch (e) { _addStatus('Error saving device info: $e'); }
//
//   }
//
//   Future<Map<String, String>?> _getSavedDeviceInfo() async {
//
//     try {
//
//       final prefs = await SharedPreferences.getInstance();
//
//       final mac  = prefs.getString(_prefDeviceMacKey);
//
//       final name = prefs.getString(_prefDeviceNameKey);
//
//       if (mac != null && name != null) return {'mac': mac, 'name': name};
//
//     } catch (_) {}
//
//     return null;
//
//   }
//
//   Future<void> clearSavedDevice() async {
//
//     final prefs = await SharedPreferences.getInstance();
//
//     await prefs.remove(_prefDeviceMacKey);
//
//     await prefs.remove(_prefDeviceNameKey);
//
//   }
//
//   Future<void> toggleAutoReconnect(bool value) async {
//
//     _autoReconnect = value;
//
//     final prefs = await SharedPreferences.getInstance();
//
//     await prefs.setBool(_prefAutoReconnectKey, value);
//
//   }
//
//   // ── Auto reconnect ─────────────────────────────────────────────────────────
//
//   Future<void> _attemptAutoReconnect() async {
//
//     final deviceInfo = await _getSavedDeviceInfo();
//
//     if (deviceInfo == null) return;
//
//     _addStatus('Auto-reconnect to ${deviceInfo['name']}...');
//
//     final connected = await FlutterBluePlus.connectedDevices;
//
//     for (final d in connected) {
//
//       if (d.remoteId.str == deviceInfo['mac']) { await connectToDevice(d); return; }
//
//     }
//
//     await _scanForSavedDevice(deviceInfo['mac']!);
//
//   }
//
//   Future<void> _scanForSavedDevice(String mac) async {
//
//     if (!await _requestPermissions()) return;
//
//     _scanSubscription = FlutterBluePlus.scanResults.listen((results) async {
//
//       for (final r in results) {
//
//         if (r.device.remoteId.str == mac) {
//
//           await FlutterBluePlus.stopScan();
//
//           await connectToDevice(r.device);
//
//           return;
//
//         }
//
//       }
//
//     });
//
//     await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10), androidUsesFineLocation: true);
//
//   }
//
//   void _startReconnectTimer() {
//
//     if (!_autoReconnect) return;
//
//     if (_reconnectAttempts >= _maxReconnectAttempts) {
//
//       _addStatus('Max reconnect attempts reached');
//
//       _reconnectAttempts = 0;
//
//       return;
//
//     }
//
//     _reconnectTimer?.cancel();
//
//     _reconnectTimer = Timer(const Duration(seconds: 3), () async {
//
//       _reconnectAttempts++;
//
//       await _attemptAutoReconnect();
//
//     });
//
//   }
//
//   // ── Bluetooth state + permissions ──────────────────────────────────────────
//
//   Future<void> _checkBluetoothState() async {
//
//     try {
//
//       final state = await FlutterBluePlus.adapterState.first;
//
//       if (state == BluetoothAdapterState.unavailable) _addStatus('Bluetooth not available');
//
//       else if (state == BluetoothAdapterState.off)    _addStatus('Please turn on Bluetooth');
//
//     } catch (e) { _addStatus('Error checking Bluetooth: $e'); }
//
//   }
//
//   Future<bool> _requestPermissions() async {
//
//     try {
//
//       final statuses = await [
//
//         Permission.location, Permission.bluetooth,
//
//         Permission.bluetoothConnect, Permission.bluetoothScan,
//
//       ].request();
//
//       final ok = statuses.values.every((s) => s.isGranted);
//
//       if (!ok) _addStatus('Bluetooth permissions required');
//
//       return ok;
//
//     } catch (e) {
//
//       _addStatus('Permission error: $e');
//
//       return false;
//
//     }
//
//   }
//
//   // ── Scanning ───────────────────────────────────────────────────────────────
//
//   Future<void> startScan() async {
//
//     if (_isScanning) return;
//
//     if (!await _requestPermissions()) return;
//
//     _updateScanResults([]);
//
//     _updateScanState(true);
//
//     try {
//
//       _scanSubscription?.cancel();
//
//       _scanSubscription = FlutterBluePlus.scanResults.listen(
//
//               (r) => _updateScanResults(r), onError: (e) {});
//
//       await FlutterBluePlus.startScan(
//
//         timeout: const Duration(seconds: 15),
//
//         androidUsesFineLocation: true,
//
//         androidScanMode: AndroidScanMode.lowLatency,
//
//       );
//
//       Future.delayed(const Duration(seconds: 15), stopScan);
//
//     } catch (e) {
//
//       _addStatus('Scan error: $e');
//
//       _updateScanState(false);
//
//     }
//
//   }
//
//   Future<void> stopScan() async {
//
//     await FlutterBluePlus.stopScan();
//
//     _updateScanState(false);
//
//   }
//
//   // ── Connection ─────────────────────────────────────────────────────────────
//
//   Future<void> connectToDevice(BluetoothDevice device) async {
//
//     if (_isConnecting) return;
//
//     _isConnecting = true;
//
//     try {
//
//       final current = await device.connectionState.first;
//
//       if (current == BluetoothConnectionState.connected) {
//
//         await _onDeviceConnected(device);
//
//         return;
//
//       }
//
//       _connectionSubscription?.cancel();
//
//       _connectionSubscription = device.connectionState.listen((s) {
//
//         _updateConnectionState(s);
//
//         if (s == BluetoothConnectionState.connected) {
//
//           _reconnectAttempts = 0;
//
//           _reconnectTimer?.cancel();
//
//           _onDeviceConnected(device);
//
//         } else if (s == BluetoothConnectionState.disconnected) {
//
//           _onDeviceDisconnected();
//
//           if (_autoReconnect) _startReconnectTimer();
//
//         }
//
//       });
//
//       await device.connect(autoConnect: false, timeout: const Duration(seconds: 15));
//
//       await _saveDeviceInfo(
//
//         device.remoteId.str,
//
//         device.platformName.isNotEmpty ? device.platformName : 'Unknown',
//
//       );
//
//     } catch (e) {
//
//       _addStatus('Connection failed: $e');
//
//       _isConnecting = false;
//
//       if (_autoReconnect) _startReconnectTimer();
//
//     }
//
//   }
//
//   Future<void> _onDeviceConnected(BluetoothDevice device) async {
//
//     _connectedDevice = device;
//
//     _isConnecting = false;
//
//     _isConnected = true;
//
//     debugPrint('[BLE] Device connected: ${device.remoteId.str}');
//
//     await discoverServices();
//
//   }
//
//   void _onDeviceDisconnected() {
//
//     _connectedDevice = null;
//
//     _isConnected = false;
//
//     _updateServices([]);
//
//     _selectedCharacteristic = null;
//
//     _characteristicSubscription?.cancel();
//
//     _addStatus('Device disconnected');
//
//   }
//
//   Future<void> disconnectDevice() async {
//
//     if (_connectedDevice == null) return;
//
//     _reconnectTimer?.cancel();
//
//     final prev = _autoReconnect;
//
//     _autoReconnect = false;
//
//     await _connectedDevice!.disconnect();
//
//     _connectionSubscription?.cancel();
//
//     _autoReconnect = prev;
//
//   }
//
//   Future<void> disconnect() async {
//
//     try {
//
//       if (_connectedDevice != null && _isConnected) {
//
//         await _connectedDevice!.disconnect();
//
//         _isConnected = false;
//
//         _connectedDevice = null;
//
//       }
//
//     } catch (_) {
//
//       _isConnected = false;
//
//       _connectedDevice = null;
//
//     }
//
//   }
//
//   // ── Service discovery ──────────────────────────────────────────────────────
//
//   Future<void> discoverServices() async {
//
//     if (_connectedDevice == null) return;
//
//     try {
//
//       final services = await _connectedDevice!.discoverServices();
//
//       _updateServices(services);
//
//       _autoSelectWritableCharacteristic();
//
//       await _autoSubscribeToNusTx();
//
//     } catch (e) { _addStatus('Service discovery error: $e'); }
//
//   }
//
//   void _autoSelectWritableCharacteristic() {
//
//     _selectedCharacteristic = null;
//
//     for (final s in _services) {
//
//       if (s.serviceUuid.toString().toLowerCase() != _nusServiceUuid) continue;
//
//       for (final c in s.characteristics) {
//
//         if (c.characteristicUuid.toString().toLowerCase() == _nusRxCharUuid) {
//
//           _selectedCharacteristic = c;
//
//           _addStatus('Selected NUS RX characteristic');
//
//           return;
//
//         }
//
//       }
//
//     }
//
//     for (final s in _services) {
//
//       for (final c in s.characteristics) {
//
//         if (c.characteristicUuid.toString().toLowerCase().contains('6e400002')) {
//
//           _selectedCharacteristic = c;
//
//           _addStatus('Selected RX char (UUID fallback)');
//
//           return;
//
//         }
//
//       }
//
//     }
//
//     const skipUuids = <String>{
//
//       '00002a05', '00002b29', '00002b2a', '00002902', '00002803',
//
//       '00001800', '00001801',
//
//     };
//
//     for (final s in _services) {
//
//       for (final c in s.characteristics) {
//
//         final uuid = c.characteristicUuid.toString().toLowerCase();
//
//         final base8 = uuid.replaceAll('-', '').padLeft(8, '0').substring(0, 8);
//
//         if (skipUuids.contains(base8)) continue;
//
//         if (c.properties.write || c.properties.writeWithoutResponse) {
//
//           _selectedCharacteristic = c;
//
//           _addStatus('Selected writable char (fallback): $uuid');
//
//           return;
//
//         }
//
//       }
//
//     }
//
//     _addStatus('No suitable writable characteristic found');
//
//   }
//
//   Future<void> _autoSubscribeToNusTx() async {
//
//     for (final s in _services) {
//
//       if (s.serviceUuid.toString().toLowerCase() != _nusServiceUuid) continue;
//
//       for (final c in s.characteristics) {
//
//         final uuid = c.characteristicUuid.toString().toLowerCase();
//
//         if (uuid == _nusTxCharUuid || uuid.contains('6e400003')) {
//
//           if (c.properties.notify || c.properties.indicate) {
//
//             debugPrint('[BLE] Auto-subscribing to NUS TX notifications');
//
//             await subscribeToCharacteristic(c);
//
//             return;
//
//           }
//
//         }
//
//       }
//
//     }
//
//     debugPrint('[BLE] NUS TX characteristic not found — skipping auto-subscribe');
//
//   }
//
//   // ── Data communication ─────────────────────────────────────────────────────
//
//   Future<void> subscribeToCharacteristic(BluetoothCharacteristic characteristic) async {
//
//     if (!characteristic.properties.notify && !characteristic.properties.indicate) {
//
//       _addStatus('Characteristic does not support notifications');
//
//       return;
//
//     }
//
//     await characteristic.setNotifyValue(true);
//
//     _characteristicSubscription?.cancel();
//
//     _characteristicSubscription = characteristic.lastValueStream.listen((value) {
//
//       if (value.isEmpty) return;
//
//       try {
//
//         final dataStr = utf8.decode(value).trim();
//
//         _receivedData += '${DateTime.now().toString().substring(11, 19)}: $dataStr\n';
//
//         _processBlePayload(dataStr);
//
//       } catch (e) {
//
//         _addStatus('Notification decode error: $e');
//
//       }
//
//     });
//
//     _addStatus('Subscribed: ${characteristic.characteristicUuid}');
//
//   }
//
//   Future<void> readCharacteristic(BluetoothCharacteristic characteristic) async {
//
//     try {
//
//       if (!characteristic.properties.read) {
//
//         _addStatus('Characteristic does not support read');
//
//         return;
//
//       }
//
//       final value   = await characteristic.read();
//
//       final dataStr = utf8.decode(value).trim();
//
//       _receivedData += 'Read: $dataStr\n';
//
//       _processBlePayload(dataStr);
//
//       _addStatus('Read processed');
//
//     } catch (e) { _addStatus('Read error: $e'); }
//
//   }
//
//   // ── Core BLE payload processor ─────────────────────────────────────────────
//
//   //
//
//   // This is the KEY method. It normalises every BLE payload — whether raw
//
//   // string or JSON — into a (topic, stringValue) pair and hands it to
//
//   // SeatDataService.dispatch(), which applies the MQTT-gate before updating
//
//   // any notifier.
//
//   void _processBlePayload(String raw) {
//
//     if (raw.isEmpty) return;
//
//     if (raw.startsWith('{') && raw.endsWith('}')) {
//
//       try {
//
//         final decoded = jsonDecode(raw);
//
//         if (decoded is Map<String, dynamic>) {
//
//           _handleIncomingBleJson(decoded);
//
//           return;
//
//         }
//
//       } catch (e) {
//
//         _addStatus('JSON decode error: $e');
//
//       }
//
//     }
//
//     // Fall through to raw seat-height format: "D:123 O:1 HW1:0 HW2:1"
//
//     SeatDataService.instance.dispatch('seat/Height', raw, fromBle: true);
//
//   }
//
//   // ── JSON payload handler ───────────────────────────────────────────────────
//
//   //
//
//   // Normalises BLE JSON into the same (topic, stringValue) contract used by
//
//   // MQTT. Supports two value formats from firmware:
//
//   //
//
//   //   A) Explicit topic:
//
//   //      { "topic": "seat/feedback/suspension/compressor1", "value": "0" }
//
//   //
//
//   //   B) Embedded raw string on seat/Height topic:
//
//   //      { "topic": "seat/Height", "text": "D:123 O:1 HW1:0 HW2:1" }
//
//   //
//
//   //   C) Numeric value for a known topic:
//
//   //      { "topic": "seat/occupancy", "value": 1 }
//
//   void _handleIncomingBleJson(Map<String, dynamic> json) {
//
//     final topic = json['topic']?.toString();
//
//     if (topic == null) {
//
//       _addStatus('[BLE] JSON has no topic field: $json');
//
//       return;
//
//     }
//
//     // Handle "text" sub-field (raw seat-height payload embedded in JSON).
//
//     final text = json['text']?.toString();
//
//     if (text != null && text.isNotEmpty) {
//
//       SeatDataService.instance.dispatch(topic, text, fromBle: true);
//
//       return;
//
//     }
//
//     // Normalise value to string for SeatDataService.dispatch.
//
//     final rawValue = json['value'];
//
//     final valueStr = rawValue?.toString() ?? '';
//
//     SeatDataService.instance.dispatch(topic, valueStr, fromBle: true);
//
//   }
//
//   // ── Send ───────────────────────────────────────────────────────────────────
//
//   Future<void> sendData(String data) async {
//
//     if (_isDisposed || _selectedCharacteristic == null) return;
//
//     try {
//
//       final bytes = utf8.encode(data);
//
//       debugPrint('[BLE] Sending ${bytes.length}B → ${_selectedCharacteristic!.characteristicUuid}: $data');
//
//       await _selectedCharacteristic!.write(
//
//         bytes,
//
//         withoutResponse: _selectedCharacteristic!.properties.writeWithoutResponse,
//
//       );
//
//     } catch (e) { _addStatus('Write error: $e'); }
//
//   }
//
//   void selectCharacteristic(BluetoothCharacteristic c) {
//
//     _selectedCharacteristic = c;
//
//     debugPrint('[BLE] Characteristic manually selected: ${c.characteristicUuid}');
//
//   }
//
//   // ── Getters ────────────────────────────────────────────────────────────────
//
//   BluetoothConnectionState   get connectionState         => _connectionState;
//
//   BluetoothDevice?           get connectedDevice         => _connectedDevice;
//
//   bool                       get isScanning              => _isScanning;
//
//   bool                       get isConnecting            => _isConnecting;
//
//   bool                       get isConnected             => _isConnected;
//
//   List<ScanResult>           get scanResults             => _scanResults;
//
//   List<BluetoothService>     get services                => _services;
//
//   BluetoothCharacteristic?   get selectedCharacteristic  => _selectedCharacteristic;
//
//   bool                       get autoReconnect           => _autoReconnect;
//
//   String                     get receivedData            => _receivedData;
//
// }


import 'dart:convert';

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'package:permission_handler/permission_handler.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:smart_seat_solutions/Services/seatDataService.dart';

import 'package:smart_seat_solutions/services/offline_queue_service.dart';

import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_log_service.dart';


typedef MqttPublishCallback = Future<void> Function(String topic, String message);

class BLEService {

  static final BLEService _instance = BLEService._internal();

  factory BLEService() => _instance;

  BLEService._internal();

  // ── MQTT gating ────────────────────────────────────────────────────────────

  void setMqttConnectionListenable(ValueListenable<bool> notifier) {

    // Register on SeatDataService so the gate is centralised there.

    SeatDataService.instance.setMqttConnectionNotifier(notifier);

  }

  // ── Offline queue ──────────────────────────────────────────────────────────

  final OfflineQueueService _offlineQueue = OfflineQueueService();

  final FlutterSecureStorage _store = const FlutterSecureStorage();

  Future<String?> _currentUserId() async {

    try {

      final fromSecure = await _store.read(key: 'app:last_user_id');

      if (fromSecure != null && fromSecure.isNotEmpty) return fromSecure;

    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();

    return prefs.getInt('userId')?.toString();

  }

  Future<void> _logCommandOffline({required Map<String, dynamic> commandPayload}) async {

    final deviceId = _connectedDevice?.remoteId.str ?? 'unknown';

    await BleLogService.instance.logCommand(

      commandPayload: commandPayload,

      deviceId: deviceId,

    );

    debugPrint('[BLE] Offline log: ${commandPayload['topic']} = ${commandPayload['value']}');

  }

  Future<void> sendCommand({

    required String topic,

    required dynamic value,

    MqttPublishCallback? mqttPublish,

  }) async {

    final userId    = await _currentUserId();

    final timestamp = DateTime.now().toUtc().toIso8601String();

    final commandPayload = {

      'userId': userId != null ? int.tryParse(userId) ?? userId : null,

      'topic': topic,

      'value': value,

      'timestamp': timestamp,

    };

    // Physical BLE send

    if (_selectedCharacteristic != null) {

      await sendData(jsonEncode(commandPayload));

    }

    // MQTT or offline

    final mqttConnected = SeatDataService.instance.mqttConnected;

    if (mqttConnected && mqttPublish != null) {

      try {

        await mqttPublish(topic, jsonEncode(commandPayload));

        debugPrint('[BLE] Command published via MQTT: $topic=$value');

      } catch (e) {

        debugPrint('[BLE] MQTT publish failed, logging offline: $e');

        await _logCommandOffline(commandPayload: commandPayload);

      }

    } else {

      debugPrint('[BLE] MQTT offline — logging: $topic=$value');

      await _logCommandOffline(commandPayload: commandPayload);

    }

  }

  // ── Scanning state ─────────────────────────────────────────────────────────

  bool _isScanning = false;

  bool _isConnecting = false;

  List<ScanResult> _scanResults = [];

  BluetoothDevice? _connectedDevice;

  BluetoothConnectionState _connectionState = BluetoothConnectionState.disconnected;

  List<BluetoothService> _services = [];

  BluetoothCharacteristic? _selectedCharacteristic;

  String _receivedData = '';

  bool _isConnected = false;

  bool _isDisposed = false;

  bool _autoReconnect = true;

  int _reconnectAttempts = 0;

  static const int _maxReconnectAttempts = 5;

  Timer? _reconnectTimer;

  static const String _prefDeviceMacKey      = 'last_connected_device_mac';

  static const String _prefDeviceNameKey     = 'last_connected_device_name';

  static const String _prefAutoReconnectKey  = 'auto_reconnect_enabled';

  static const String _nusServiceUuid = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';

  static const String _nusRxCharUuid  = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';

  static const String _nusTxCharUuid  = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

  StreamSubscription<List<ScanResult>>? _scanSubscription;

  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  StreamSubscription<List<int>>? _characteristicSubscription;

  final StreamController<String>                         _statusController          = StreamController<String>.broadcast();

  final StreamController<bool>                           _scanStateController       = StreamController<bool>.broadcast();

  final StreamController<List<ScanResult>>               _scanResultsController     = StreamController<List<ScanResult>>.broadcast();

  final StreamController<BluetoothConnectionState>       _connectionStateController = StreamController<BluetoothConnectionState>.broadcast();

  final StreamController<List<BluetoothService>>         _servicesController        = StreamController<List<BluetoothService>>.broadcast();

  Stream<String>                         get statusStream          => _statusController.stream;

  Stream<bool>                           get scanStateStream       => _scanStateController.stream;

  Stream<List<ScanResult>>               get scanResultsStream     => _scanResultsController.stream;

  Stream<BluetoothConnectionState>       get connectionStateStream => _connectionStateController.stream;

  Stream<List<BluetoothService>>         get servicesStream        => _servicesController.stream;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  Future<void> initialize() async {

    await _checkBluetoothState();

    await _loadPreferences();

    if (_autoReconnect) await _attemptAutoReconnect();

  }

  void dispose() {

    _isDisposed = true;

    _reconnectTimer?.cancel();

    _scanSubscription?.cancel();

    _connectionSubscription?.cancel();

    _characteristicSubscription?.cancel();

    FlutterBluePlus.stopScan();

    for (final ctrl in [

      _statusController, _scanStateController, _scanResultsController,

      _connectionStateController, _servicesController,

    ]) {

      if (!ctrl.isClosed) ctrl.close();

    }

  }

  // ── Status helpers ─────────────────────────────────────────────────────────

  void _addStatus(String status) {

    if (!_isDisposed && !_statusController.isClosed) {

      _statusController.add(status);

      debugPrint('[BLE] $status');

    }

  }

  void _updateScanState(bool s)                        { _isScanning = s;   if (!_scanStateController.isClosed)       _scanStateController.add(s); }

  void _updateScanResults(List<ScanResult> r)          { _scanResults = r;  if (!_scanResultsController.isClosed)     _scanResultsController.add(r); }

  void _updateConnectionState(BluetoothConnectionState s) { _connectionState = s; if (!_connectionStateController.isClosed) _connectionStateController.add(s); }

  void _updateServices(List<BluetoothService> s)       { _services = s;     if (!_servicesController.isClosed)        _servicesController.add(s); }

  // ── Preferences ────────────────────────────────────────────────────────────

  Future<void> _loadPreferences() async {

    try {

      final prefs = await SharedPreferences.getInstance();

      _autoReconnect = prefs.getBool(_prefAutoReconnectKey) ?? true;

    } catch (e) { _addStatus('Error loading preferences: $e'); }

  }

  Future<void> _saveDeviceInfo(String mac, String name) async {

    try {

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(_prefDeviceMacKey, mac);

      await prefs.setString(_prefDeviceNameKey, name);

    } catch (e) { _addStatus('Error saving device info: $e'); }

  }

  Future<Map<String, String>?> _getSavedDeviceInfo() async {

    try {

      final prefs = await SharedPreferences.getInstance();

      final mac  = prefs.getString(_prefDeviceMacKey);

      final name = prefs.getString(_prefDeviceNameKey);

      if (mac != null && name != null) return {'mac': mac, 'name': name};

    } catch (_) {}

    return null;

  }

  Future<void> clearSavedDevice() async {

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_prefDeviceMacKey);

    await prefs.remove(_prefDeviceNameKey);

  }

  Future<void> toggleAutoReconnect(bool value) async {

    _autoReconnect = value;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_prefAutoReconnectKey, value);

  }

  // ── Auto reconnect ─────────────────────────────────────────────────────────

  Future<void> _attemptAutoReconnect() async {

    final deviceInfo = await _getSavedDeviceInfo();

    if (deviceInfo == null) return;

    _addStatus('Auto-reconnect to ${deviceInfo['name']}...');

    final connected = await FlutterBluePlus.connectedDevices;

    for (final d in connected) {

      if (d.remoteId.str == deviceInfo['mac']) { await connectToDevice(d); return; }

    }

    await _scanForSavedDevice(deviceInfo['mac']!);

  }

  Future<void> _scanForSavedDevice(String mac) async {

    if (!await _requestPermissions()) return;

    _scanSubscription = FlutterBluePlus.scanResults.listen((results) async {

      for (final r in results) {

        if (r.device.remoteId.str == mac) {

          await FlutterBluePlus.stopScan();

          await connectToDevice(r.device);

          return;

        }

      }

    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10), androidUsesFineLocation: true);

  }

  void _startReconnectTimer() {

    if (!_autoReconnect) return;

    if (_reconnectAttempts >= _maxReconnectAttempts) {

      _addStatus('Max reconnect attempts reached');

      _reconnectAttempts = 0;

      return;

    }

    _reconnectTimer?.cancel();

    _reconnectTimer = Timer(const Duration(seconds: 3), () async {

      _reconnectAttempts++;

      await _attemptAutoReconnect();

    });

  }

  // ── Bluetooth state + permissions ──────────────────────────────────────────

  Future<void> _checkBluetoothState() async {

    try {

      final state = await FlutterBluePlus.adapterState.first;

      if (state == BluetoothAdapterState.unavailable) _addStatus('Bluetooth not available');

      else if (state == BluetoothAdapterState.off)    _addStatus('Please turn on Bluetooth');

    } catch (e) { _addStatus('Error checking Bluetooth: $e'); }

  }

  Future<bool> _requestPermissions() async {

    try {

      final statuses = await [

        Permission.location, Permission.bluetooth,

        Permission.bluetoothConnect, Permission.bluetoothScan,

      ].request();

      final ok = statuses.values.every((s) => s.isGranted);

      if (!ok) _addStatus('Bluetooth permissions required');

      return ok;

    } catch (e) {

      _addStatus('Permission error: $e');

      return false;

    }

  }

  // ── Scanning ───────────────────────────────────────────────────────────────

  Future<void> startScan() async {

    if (_isScanning) return;

    if (!await _requestPermissions()) return;

    _updateScanResults([]);

    _updateScanState(true);

    try {

      _scanSubscription?.cancel();

      _scanSubscription = FlutterBluePlus.scanResults.listen(

              (r) => _updateScanResults(r), onError: (e) {});

      await FlutterBluePlus.startScan(

        timeout: const Duration(seconds: 15),

        androidUsesFineLocation: true,

        androidScanMode: AndroidScanMode.lowLatency,

      );

      Future.delayed(const Duration(seconds: 15), stopScan);

    } catch (e) {

      _addStatus('Scan error: $e');

      _updateScanState(false);

    }

  }

  Future<void> stopScan() async {

    await FlutterBluePlus.stopScan();

    _updateScanState(false);

  }

  // ── Connection ─────────────────────────────────────────────────────────────

  Future<void> connectToDevice(BluetoothDevice device) async {

    if (_isConnecting) return;

    _isConnecting = true;

    try {

      final current = await device.connectionState.first;

      if (current == BluetoothConnectionState.connected) {

        await _onDeviceConnected(device);

        return;

      }

      _connectionSubscription?.cancel();

      _connectionSubscription = device.connectionState.listen((s) {

        _updateConnectionState(s);

        if (s == BluetoothConnectionState.connected) {

          _reconnectAttempts = 0;

          _reconnectTimer?.cancel();

          _onDeviceConnected(device);

        } else if (s == BluetoothConnectionState.disconnected) {

          _onDeviceDisconnected();

          if (_autoReconnect) _startReconnectTimer();

        }

      });

      await device.connect(autoConnect: false, timeout: const Duration(seconds: 15));

      await _saveDeviceInfo(

        device.remoteId.str,

        device.platformName.isNotEmpty ? device.platformName : 'Unknown',

      );

    } catch (e) {

      _addStatus('Connection failed: $e');

      _isConnecting = false;

      if (_autoReconnect) _startReconnectTimer();

    }

  }

  Future<void> _onDeviceConnected(BluetoothDevice device) async {

    _connectedDevice = device;

    _isConnecting = false;

    _isConnected = true;

    debugPrint('[BLE] Device connected: ${device.remoteId.str}');

    await discoverServices();

  }

  void _onDeviceDisconnected() {

    _connectedDevice = null;

    _isConnected = false;

    _updateServices([]);

    _selectedCharacteristic = null;

    _characteristicSubscription?.cancel();

    _addStatus('Device disconnected');

  }

  Future<void> disconnectDevice() async {

    if (_connectedDevice == null) return;

    _reconnectTimer?.cancel();

    final prev = _autoReconnect;

    _autoReconnect = false;

    await _connectedDevice!.disconnect();

    _connectionSubscription?.cancel();

    _autoReconnect = prev;

  }

  Future<void> disconnect() async {

    try {

      if (_connectedDevice != null && _isConnected) {

        await _connectedDevice!.disconnect();

        _isConnected = false;

        _connectedDevice = null;

      }

    } catch (_) {

      _isConnected = false;

      _connectedDevice = null;

    }

  }

  // ── Service discovery ──────────────────────────────────────────────────────


  Future<void> discoverServices() async {
    if (_connectedDevice == null) return;

    try {
      debugPrint('[BLE] 🚀 Starting service discovery...');
      final services = await _connectedDevice!.discoverServices();
      _updateServices(services);
      _addStatus('✅ Found ${services.length} services');

      // Print debug info once
      for (final service in services) {
        debugPrint('[BLE] Service: ${service.serviceUuid}');
        for (final char in service.characteristics) {
          final props = <String>[];
          if (char.properties.notify) props.add('NOTIFY');
          if (char.properties.indicate) props.add('INDICATE');
          if (char.properties.write) props.add('WRITE');
          debugPrint('   Char: ${char.characteristicUuid} → [${props.join(', ')}]');
        }
      }

      _autoSelectWritableCharacteristic();

      // Let discovery settle, then subscribe with fresh re-discovery
      debugPrint('[BLE] ⏳ Waiting 1s before subscription...');
      await Future.delayed(const Duration(seconds: 2));

      await _autoSubscribeToNotificationCharacteristics();

    } catch (e) {
      debugPrint('[BLE] ❌ Service discovery failed: $e');
      _addStatus('Service discovery error: $e');
    }
  }




  Future<void> _autoSubscribeToNotificationCharacteristics() async {

    debugPrint('🔥 [BLE] SIMPLE TX SUBSCRIBE START');

    await Future.delayed(const Duration(seconds: 2)); // 🔥 CRITICAL

    for (final service in _services) {

      for (final char in service.characteristics) {

        final uuid = char.characteristicUuid.toString().toLowerCase();

        if (uuid.contains('6e400003')) {

          debugPrint('🎯 FOUND TX CHARACTERISTIC → $uuid');

          if (!(char.properties.notify || char.properties.indicate)) {

            debugPrint('❌ TX char does not support notify');

            return;

          }

          try {

            await char.setNotifyValue(true);

            debugPrint('✅ NOTIFICATION ENABLED SUCCESS');

            _characteristicSubscription?.cancel();

            _characteristicSubscription = char.lastValueStream.listen(

                  (value) {

                if (value.isEmpty) return;

                final dataStr = utf8.decode(value).trim();

                debugPrint('🔥 FROM PI: $dataStr');

                _receivedData +=

                '${DateTime.now().toString().substring(11, 19)}: $dataStr\n';

                _processBlePayload(dataStr);

              },

              onError: (e) => debugPrint('❌ STREAM ERROR: $e'),

            );

            _addStatus('✅ TX Notifications Active');

            return;

          } catch (e) {

            debugPrint('❌ SUBSCRIBE FAILED: $e');

          }

        }

      }

    }

    debugPrint('❌ TX CHARACTERISTIC NOT FOUND');

  }


  void _autoSelectWritableCharacteristic() {

    _selectedCharacteristic = null;

    for (final s in _services) {

      if (s.serviceUuid.toString().toLowerCase() != _nusServiceUuid) continue;

      for (final c in s.characteristics) {

        if (c.characteristicUuid.toString().toLowerCase() == _nusRxCharUuid) {

          _selectedCharacteristic = c;

          _addStatus('Selected NUS RX characteristic');

          return;

        }

      }

    }

    for (final s in _services) {

      for (final c in s.characteristics) {

        if (c.characteristicUuid.toString().toLowerCase().contains('6e400002')) {

          _selectedCharacteristic = c;

          _addStatus('Selected RX char (UUID fallback)');

          return;

        }

      }

    }

    const skipUuids = <String>{

      '00002a05', '00002b29', '00002b2a', '00002902', '00002803',

      '00001800', '00001801',

    };

    for (final s in _services) {

      for (final c in s.characteristics) {

        final uuid = c.characteristicUuid.toString().toLowerCase();

        final base8 = uuid.replaceAll('-', '').padLeft(8, '0').substring(0, 8);

        if (skipUuids.contains(base8)) continue;

        if (c.properties.write || c.properties.writeWithoutResponse) {

          _selectedCharacteristic = c;

          _addStatus('Selected writable char (fallback): $uuid');

          return;

        }

      }

    }

    _addStatus('No suitable writable characteristic found');

  }


  Future<void> subscribeToCharacteristic(BluetoothCharacteristic characteristic) async {
    final uuid = characteristic.characteristicUuid.toString();
    debugPrint('[BLE] 🔄 Attempting subscribe → $uuid');

    if (!characteristic.properties.notify && !characteristic.properties.indicate) {
      debugPrint('[BLE] ❌ $uuid does NOT support notify/indicate');
      return;
    }

    try {
      debugPrint('[BLE] 📡 Calling setNotifyValue(true)...');
      await characteristic.setNotifyValue(true);
      debugPrint('[BLE] ✅ setNotifyValue SUCCESS');

      _characteristicSubscription?.cancel();
      _characteristicSubscription = characteristic.lastValueStream.listen(
              (value) {
            if (value.isEmpty) return;
            final dataStr = utf8.decode(value).trim();
            debugPrint('[BLE RAW] 🎉 RECEIVED ${value.length}B: "$dataStr"');
            _receivedData += '${DateTime.now().toString().substring(11, 19)}: $dataStr\n';
            _processBlePayload(dataStr);
          },
          onError: (error) {
            debugPrint('[BLE] ❌ Stream ERROR: $error');
          },
          onDone: () {
            debugPrint('[BLE] 📴 Stream CLOSED');
          }
      );

      debugPrint('[BLE] 🎉 FULLY SUBSCRIBED → $uuid');
      _addStatus('✅ Notifications active: $uuid');

    } catch (e) {
      debugPrint('[BLE] ❌ SUBSCRIBE FAILED → $uuid : $e');
      _addStatus('Subscribe failed: $e');
    }
  }

  Future<void> readCharacteristic(BluetoothCharacteristic characteristic) async {

    try {

      if (!characteristic.properties.read) {

        _addStatus('Characteristic does not support read');

        return;

      }

      final value   = await characteristic.read();

      final dataStr = utf8.decode(value).trim();

      _receivedData += 'Read: $dataStr\n';

      debugPrint('[BLE RAW] Read raw bytes (${value.length}B): $dataStr');

      _processBlePayload(dataStr);

      _addStatus('Read processed');

    } catch (e) { _addStatus('Read error: $e'); }

  }

  // ── Core BLE payload processor ─────────────────────────────────────────────

  //

  // Normalises every BLE payload — whether raw string or JSON — into a

  // (topic, stringValue) pair and hands it to SeatDataService.dispatch(),

  // which applies the MQTT-gate before updating any notifier.

  //

  // BLE is a FALLBACK mechanism: SeatDataService.dispatch(fromBle: true)

  // suppresses the update automatically when MQTT is connected.

  void _processBlePayload(String raw) {

    if (raw.isEmpty) return;

    debugPrint('[BLE PAYLOAD] Processing payload: "$raw"');

    if (raw.startsWith('{') && raw.endsWith('}')) {

      try {

        final decoded = jsonDecode(raw);

        debugPrint('[BLE JSON] Decoded JSON: $decoded');

        if (decoded is Map<String, dynamic>) {

          _handleIncomingBleJson(decoded);

          return;

        }

      } catch (e) {

        _addStatus('JSON decode error: $e');

        debugPrint('[BLE JSON] Failed to decode JSON: $e  Raw: "$raw"');

      }

    }

    // Fall through to raw seat-height format: "D:123" / "O:1" / "HW1:0" / "HW2:1"

    debugPrint('[BLE PAYLOAD] Not JSON — dispatching as raw seat/Height: "$raw"');

    SeatDataService.instance.dispatch('seat/Height', raw, fromBle: true);

  }

  // ── JSON payload handler ───────────────────────────────────────────────────



  void _handleIncomingBleJson(Map<String, dynamic> json) {

    final rawTopic = json['topic']?.toString();

    if (rawTopic == null) {

      debugPrint('[BLE JSON] ⚠️  No "topic" field found in JSON: $json');

      _addStatus('[BLE] JSON has no topic field: $json');

      return;

    }

    // Normalise topic to lowercase for case-insensitive matching.

    final topic = rawTopic.trim().toLowerCase();

    // Extract value — support both String and numeric firmware payloads.

    final rawValue = json['value'];

    final valueStr = rawValue?.toString().trim() ?? '';

    debugPrint('[BLE JSON] ▶ topic="$topic"  value="$valueStr"  (original topic="$rawTopic")');

    // ── seat/height  → multiplexed: D, HW1, HW2, O ─────────────────────────

    //

    // Your BLE firmware sends each field as a separate JSON message, e.g.:

    //   { "topic": "seat/height", "value": "HW1:1" }

    //

    // SeatDataService._parseMultiplexedSeatPayload() already knows how to

    // split "D:204", "HW1:1", "HW2:0", "O:1" — so we just forward the value

    // string as-is on the canonical "seat/Height" topic.

    if (topic == 'seat/height') {

      debugPrint('[BLE JSON] → Forwarding to seat/Height dispatcher. value="$valueStr"');

      SeatDataService.instance.dispatch('seat/Height', valueStr, fromBle: true);

      return;

    }

    // ── BLE Gateway communication status ────────────────────────────────
// Payload: {"topic": "seat/ble/status", "value": "BS:1"}
    if (topic == 'seat/ble/status') {
      debugPrint('[BLE JSON] → Forwarding BLE status topic value="$valueStr"');
      SeatDataService.instance.dispatch('seat/ble/status', valueStr, fromBle: true);
      return;
    }
    // ── Actuator feedback topics ─────────────────────────────────────────────

    //

    // These are passed straight through. SeatDataService only acts when

    // value == "0" (forcing the notifier OFF), so the string "0" is correct.

    //

    // Supported topics (lowercase):

    //   seat/feedback/suspension/compressor1

    //   seat/feedback/suspension/valve1

    //   seat/feedback/lumbar/compressor2

    //   seat/feedback/lumbar/valve2

    //   seat/feedback/lumbar/valve3

    const feedbackPrefix = 'seat/feedback/';

    if (topic.startsWith(feedbackPrefix)) {

      // Re-use the original (mixed-case) topic so it matches the switch cases

      // in SeatDataService.dispatch() exactly.

      debugPrint('[BLE JSON] → Forwarding feedback topic "$rawTopic" value="$valueStr"');

      SeatDataService.instance.dispatch(rawTopic.trim(), valueStr, fromBle: true);

      return;

    }

    // ── Explicit BLE-only topics (occupancy / hw flags sent standalone) ──────

    //

    // Some firmware builds may still send these on separate topics.

    // Forward them directly so SeatDataService can handle them.

    if (topic == 'seat/occupancy' || topic == 'seat/hw1' || topic == 'seat/hw2') {

      debugPrint('[BLE JSON] → Forwarding standalone topic "$rawTopic" value="$valueStr"');

      SeatDataService.instance.dispatch(rawTopic.trim(), valueStr, fromBle: true);

      return;

    }

    // ── Unrecognised topic ───────────────────────────────────────────────────

    debugPrint('[BLE JSON] ⚠️  Unrecognised topic "$rawTopic" — ignoring. Full JSON: $json');

    _addStatus('[BLE] Unknown topic: $rawTopic');

  }

  // ── Send ───────────────────────────────────────────────────────────────────

  Future<void> sendData(String data) async {

    if (_isDisposed || _selectedCharacteristic == null) return;

    try {

      final bytes = utf8.encode(data);

      debugPrint('[BLE SEND] Sending ${bytes.length}B → ${_selectedCharacteristic!.characteristicUuid}: $data');

      await _selectedCharacteristic!.write(

        bytes,

        withoutResponse: _selectedCharacteristic!.properties.writeWithoutResponse,

      );

    } catch (e) { _addStatus('Write error: $e'); }

  }

  void selectCharacteristic(BluetoothCharacteristic c) {

    _selectedCharacteristic = c;

    debugPrint('[BLE] Characteristic manually selected: ${c.characteristicUuid}');

  }

  // ── Getters ────────────────────────────────────────────────────────────────

  BluetoothConnectionState   get connectionState         => _connectionState;

  BluetoothDevice?           get connectedDevice         => _connectedDevice;

  bool                       get isScanning              => _isScanning;

  bool                       get isConnecting            => _isConnecting;

  bool                       get isConnected             => _isConnected;

  List<ScanResult>           get scanResults             => _scanResults;

  List<BluetoothService>     get services                => _services;

  BluetoothCharacteristic?   get selectedCharacteristic  => _selectedCharacteristic;

  bool                       get autoReconnect           => _autoReconnect;

  String                     get receivedData            => _receivedData;

}
