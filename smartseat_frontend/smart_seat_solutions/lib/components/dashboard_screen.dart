













import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_seat_solutions/Services/config.dart';
import 'package:smart_seat_solutions/Services/mqtt_queue_service.dart';
import 'package:smart_seat_solutions/Services/seatDataService.dart';
import 'package:smart_seat_solutions/authentication/biometric_authentication/auth_service_b.dart';

import 'package:smart_seat_solutions/authentication/login_screen.dart';
import 'package:smart_seat_solutions/components/climate_screen.dart';
import 'package:smart_seat_solutions/components/lumbar_screen.dart';
import 'package:smart_seat_solutions/components/voice_assistant_screen.dart';
import 'package:smart_seat_solutions/models/stroke_count_model.dart';
import 'package:smart_seat_solutions/models/user_profile_model.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_log_service.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/bluettoth_scanner.dart';
import 'package:smart_seat_solutions/sharedFiles/custom_bottom_nav.dart';
import 'package:smart_seat_solutions/sharedFiles/splash_screen.dart';
import 'package:smart_seat_solutions/sharedFiles/stroke_count_card.dart';
import 'package:smart_seat_solutions/sharedFiles/user_profile_screen.dart';
import 'package:smart_seat_solutions/widgets/stat_card.dart';
import 'package:smart_seat_solutions/components/suspension_screen.dart';
import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
import 'package:smart_seat_solutions/services/offline_queue_service.dart';


class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  ThemeMode _themeMode = ThemeMode.dark;
  late MQTTService _mqttService;
  late MqttSyncService _syncService;

  late ValueNotifier<double> suspensionPercentNotifier;
  late ValueNotifier<int> lumbarLevelNotifier;

  // Lumbar toggles
  bool lumbarCompressorActive = false;
  bool valve1Active = false;
  bool valve2Active = false;

  // Climate toggles
  bool heater1Active = false;
  bool heater2Active = false;
  bool fanOn = false;

  // Suspension toggles
  bool compressorActive = false;
  bool valveActive = false;

  // Data fields
  bool systemOnline = true;
  int strokeCount = 0;

  // Seat data from MQTT
  double seatHeight = 0;
  bool seatOccupied = false;
  bool ecu1on = false;
  bool ecu2on = false;
  bool gatewayMqttConnected = false;

  // User info fields
  String? userName;
  String? userEmail;
  String? userUsername;
  int? userAge;
  String? userGender;

  bool _showLoadPersonalizationPrompt = true;
  int totalStrokeCount = 0;
  List<StrokeComponent> strokeComponents = [];

  // Comfort Index variables
  int comfortScore = 0;
  double comfortIndex = 0.0;
  String comfortStatus = 'Unknown';

  final BLEService _bleService = BLEService();
  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  final OfflineQueueService _offlineQueue = OfflineQueueService();
  final _seat = SeatDataService.instance;

  // Add these near other state variables
  // bool _hasShownBleFallbackPopup = false;
  // bool _isBleSetupDone = false; // Will be updated based on actual BLE connection
  // Connection fallback & offline mode control
  bool _hasShownBleFallbackPopup = false;
  bool _hasShownOfflineModePopup = false;
  bool _isBleSetupDone = false;
  bool _isBleStatusDialogShowing = false;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // ── Local notifiers ────────────────────────────────────────────────
    suspensionPercentNotifier = ValueNotifier<double>(0);
    lumbarLevelNotifier = ValueNotifier<int>(0);

    // ── Services ───────────────────────────────────────────────────────
    _mqttService = MQTTService();

    // ✅ CRITICAL: tell SeatDataService about MQTT connection state
    _seat.setMqttConnectionNotifier(
      _mqttService.connectionStatusNotifier,
    );

    // BLE service must also know when MQTT is active
    _bleService.setMqttConnectionListenable(
      _mqttService.connectionStatusNotifier,
    );

    // MQTT sync service (BLE queue + personalization replay)
    _syncService = MqttSyncService(
      publishFn: _mqttService.publishMessage,
    );
    _syncService.attach(_mqttService.connectionStatusNotifier);

    // ── MQTT init ──────────────────────────────────────────────────────
    _initMqtt();
    _mqttService.connectionStatusNotifier
        .addListener(_updateConnectionStatus);

    // ── Seat data listeners (MQTT + BLE unified) ───────────────────────
    _seat.seatHeightNotifier.addListener(() {
      if (!mounted) return;
      setState(() {
        seatHeight = _seat.seatHeightNotifier.value;
      });
    });

    _seat.hw1EcuNotifier.addListener(() {
      if (!mounted) return;
      setState(() {
        ecu1on = _seat.hw1EcuNotifier.value;
      });
    });

    _seat.hw2EcuNotifier.addListener(() {
      if (!mounted) return;
      setState(() {
        ecu2on = _seat.hw2EcuNotifier.value;
      });
    });

    _seat.seatOccupancyNotifier.addListener(() {
      if (!mounted) return;
      setState(() {
        seatOccupied = _seat.seatOccupancyNotifier.value;
      });
    });

    _seat.gatewayMqttConnectedNotifier.addListener(() {
      if (!mounted) return;
      setState(() {
        gatewayMqttConnected = _seat.gatewayMqttConnectedNotifier.value;
      });
      // ADD THESE TWO LINES
      if (gatewayMqttConnected) {
        _showGatewayConnectedDialog();
      } else {
        _showGatewayDisconnectedDialog();
      }
    });

    SeatDataService.instance.bleGatewayStatusNotifier
        .addListener(_onBleGatewayStatusChanged);
    // ── User / personalization bootstrap ──────────────────────────────
    _loadLocalProfile();
    _fetchUserData().then((_) {
      if (_showLoadPersonalizationPrompt && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Please click on Load button to load personalization data',
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _fetchPersonalizationData();
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  },
                  child: const Text(
                    'Load',
                    style: TextStyle(
                      color: Colors.yellowAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.blueAccent,
            duration: const Duration(seconds: 6),
          ),
        );
        _showLoadPersonalizationPrompt = false;
      }
    });

    // ── Analytics / metrics ───────────────────────────────────────────
    _fetchStrokeData();
    _fetchComfortIndex();

    // ── BLE bootstrap (fallback channel) ──────────────────────────────
    _bleService.initialize();


  }


  Future<void> _initMqtt() async {
    await _mqttService.initialize();
    // Trigger sync immediately in case MQTT was already connected before attach
    await _syncService.syncNow();
  }

  Future<void> _reconnectMqtt() async {
    await _mqttService.reconnect();
  }

  // void _updateConnectionStatus() {
  //   if (!mounted) return;
  //   setState(() {});
  // }

  void _updateConnectionStatus() {
    if (!mounted) return;

    final bool mqttConnected = _mqttService.connectionStatusNotifier.value;
    final bool bleConnected = _bleService.connectedDevice != null;

    setState(() {
      _isBleSetupDone = bleConnected;
    });

    // ── Case 1: Both MQTT and BLE are disconnected → Fully Offline Mode ──
    if (!mqttConnected && !bleConnected) {
      if (!_hasShownOfflineModePopup) {
        _showFullyOfflinePopup();
        _hasShownOfflineModePopup = true;
      }
      return;
    }

    // ── Case 2: MQTT disconnected but BLE is available → Suggest Bluetooth ──
    if (!mqttConnected && bleConnected == false && !_hasShownBleFallbackPopup) {
      _showBleFallbackPopup();
      _hasShownBleFallbackPopup = true;
    }

    // Reset offline popup flag when any connection is restored
    if (mqttConnected || bleConnected) {
      _hasShownOfflineModePopup = false;
    }
  }

  // Popup when BOTH MQTT and BLE are disconnected
  void _showFullyOfflinePopup() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.offline_bolt, color: Colors.orange),
              SizedBox(width: 12),
              Text('Offline Mode'),
            ],
          ),
          content: const Text(
            'No connection available.\n\n'
                'The app is now running in Offline Mode.\n'
                'You Need to check your internet connection or connect via bluetooth',
            style: TextStyle(fontSize: 15),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

// Existing Bluetooth fallback popup (improved)
  void _showBleFallbackPopup() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.bluetooth, color: Colors.blueAccent),
              SizedBox(width: 12),
              Text('MQTT Disconnected'),
            ],
          ),
          content: const Text(
            'MQTT connection lost.\n\n'
                'Would you like to connect via Bluetooth for continued operation?',
            style: TextStyle(fontSize: 15),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Later', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const CompleteBluetoothScanner(),
                  ),
                );
              },
              child: const Text('Connect via Bluetooth'),
            ),
          ],
        );
      },
    );
  }


  void _showGatewayConnectedDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.router, color: Colors.greenAccent),
              SizedBox(width: 12),
              Text('Gateway Connected'),
            ],
          ),
          content: const Text(
            'The seat gateway is now connected to MQTT.\n\nAll seat controls are fully operational.',
            style: TextStyle(fontSize: 15),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _showGatewayDisconnectedDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.router_outlined, color: Colors.redAccent),
              SizedBox(width: 12),
              Text('Gateway Disconnected'),
            ],
          ),
          content: const Text(
            'The seat gateway has lost its MQTT connection.\n\nSeat controls may be unavailable until the gateway reconnects.',
            style: TextStyle(fontSize: 15),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }



  void _onBleGatewayStatusChanged() {
    // ✅ Only triggers when MQTT is NOT connected (BLE fallback active)
    if (SeatDataService.instance.mqttConnected) return;

    final isActive =
        SeatDataService.instance.bleGatewayStatusNotifier.value;

    // ✅ Guard: prevent multiple dialogs
    if (_isBleStatusDialogShowing) {
      if (kDebugMode) {
        debugPrint('[UI] BLE status dialog already showing, skipping');
      }
      return;
    }

    _isBleStatusDialogShowing = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isActive ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
              color: isActive ? Colors.blue : Colors.red,
            ),
            const SizedBox(width: 8),
            Text(isActive ? 'BLE Active' : 'BLE Inactive'),
          ],
        ),
        content: Text(
          isActive
              ? 'BLE gateway communication has started.\n'
              'Data is now received via Bluetooth.'
              : 'BLE gateway communication stopped.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              _isBleStatusDialogShowing = false; // ✅ Reset on dismiss
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    ).then((_) {
      _isBleStatusDialogShowing = false; // ✅ Reset if dismissed externally
    });
  }

  // ─── User Data ──────────────────────────────────────────────────────────────
  //
  // Future<void> _fetchUserData() async {
  //   String? accessToken = await getAccessToken();
  //   String apiUrl = ApiConstants.getUserById;
  //   int? userId = await getUserId();
  //   final storage = const FlutterSecureStorage();
  //
  //   try {
  //     final response = await http.get(
  //       Uri.parse('$apiUrl$userId'),
  //       headers: {'Authorization': 'Bearer $accessToken'},
  //     );
  //
  //     if (response.statusCode == 200) {
  //       final data = json.decode(response.body);
  //       UserModel user = UserModel.fromJson(data);
  //
  //       await storage.write(
  //         key: 'u:$userId:profile_full',
  //         value: jsonEncode({
  //           'userId': userId,
  //           'name': user.name,
  //           'email': user.email,
  //           'username': user.username,
  //           'age': user.age,
  //           'gender': user.gender,
  //         }),
  //       );
  //
  //       if (!mounted) return;
  //       setState(() {
  //         userName = user.name;
  //         userEmail = user.email;
  //         userUsername = user.username;
  //         userAge = user.age;
  //         userGender = user.gender;
  //       });
  //     }
  //   } catch (e) {
  //     debugPrint('Error fetching user data: $e');
  //   }
  // }

  Future<void> _fetchUserData() async {
    String? accessToken = await getAccessToken();
    String apiUrl = ApiConstants.getUserById;
    int? userId = await getUserId();
    final storage = const FlutterSecureStorage();

    if (userId == null || userId == 0) {
      debugPrint('Invalid user ID, skipping user data fetch');
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('$apiUrl$userId'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        UserModel user = UserModel.fromJson(data);

        await storage.write(
          key: 'u:$userId:profile_full',
          value: jsonEncode({
            'userId': userId,
            'name': user.name,
            'email': user.email,
            'username': user.username,
            'age': user.age,
            'gender': user.gender,
          }),
        );

        if (!mounted) return;
        setState(() {
          userName = user.name;
          userEmail = user.email;
          userUsername = user.username;
          userAge = user.age;
          userGender = user.gender;
        });
      } else {
        debugPrint('Failed to fetch user data: Status ${response.statusCode}');
      }
    } catch (e) {
      final String errorMsg = e.toString().toLowerCase();

      if (errorMsg.contains('socketexception') ||
          errorMsg.contains('connection failed') ||
          errorMsg.contains('network is unreachable') ||
          errorMsg.contains('clientexception')) {

        // Network issue - silent for user, only clean message if needed
        debugPrint('Server is not reachable while fetching user data (offline)');

        // Optional: You can show a SnackBar here if you want user to know
        // Uncomment below if you want to inform the user:

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Server is not connected. User profile will load from local storage.'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      }
      else {
        // Unexpected error
        debugPrint('Unexpected error fetching user data: $e');
      }
    }
  }

  Future<void> _loadLocalProfile() async {
    final uid = await _secure.read(key: 'app:last_user_id');
    if (uid == null) return;
    final raw = await _secure.read(key: 'u:$uid:profile_full');
    if (raw == null) return;
    final data = jsonDecode(raw);
    setState(() {
      userName = data['name'];
      userEmail = data['email'];
      userUsername = data['username'];
      userAge = data['age'];
      userGender = data['gender'];
    });
  }

  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('accessToken') ?? '';
  }

  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('userId') ?? 0;
  }

  // ─── Personalization — SEND ─────────────────────────────────────────────────
  //
  // Uses the SAME nested payload format your API already accepts.
  // Saves to OfflineQueueService first — syncs automatically on MQTT reconnect.

  // Future<void> _sendPersonalizeData() async {
  //   final userId = await getUserId();
  //
  //   // This is the exact same payload structure your original code used
  //   final Map<String, dynamic> payload = {
  //     "userId": userId,
  //     "suspension": {
  //       "compressorActive": compressorActive ? 1 : 0,
  //       "compressorLevel": suspensionPercentNotifier.value.round(),
  //       "valveActive": valveActive ? 1 : 0,
  //     },
  //     "lumbar": {
  //       "compressorActive": lumbarCompressorActive ? 1 : 0,
  //       "compressorLevel": lumbarLevelNotifier.value,
  //       "valve1Active": valve1Active ? 1 : 0,
  //       "valve2Active": valve2Active ? 1 : 0,
  //     },
  //     "climate": {
  //       "heater1Active": heater1Active ? 1 : 0,
  //       "heater2Active": heater2Active ? 1 : 0,
  //       "fanOn": fanOn ? 1 : 0,
  //     },
  //     "timestamp": DateTime.now().toIso8601String(),
  //   };
  //
  //   // Always save to OfflineQueueService (for personalization-specific sync)
  //   await _offlineQueue.savePersonalization(
  //     userId: userId.toString(),
  //     data: payload,
  //   );
  //
  //   if (!_mqttService.connectionStatusNotifier.value) {
  //     debugPrint('[Dashboard] MQTT offline — personalization queued for sync');
  //
  //     // Also log to BleLogService so it appears in the BLE batch on reconnect
  //     final deviceId = _bleService.connectedDevice?.remoteId.str ?? 'unknown';
  //     await BleLogService.instance.logCommand(
  //       commandPayload: payload,
  //       deviceId: deviceId,
  //     );
  //     // Save to BleLogService personalization slot too (belt-and-suspenders)
  //     await BleLogService.instance.saveOfflinePersonalization(
  //         jsonEncode(payload));
  //
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text(
  //             'MQTT offline: personalization saved securely and will sync when connected.'),
  //       ),
  //     );
  //     return;
  //   }
  //
  //   // Online: publish immediately then clear dirty flag
  //   try {
  //     await _mqttService.publishMessage("seat/personalize", jsonEncode(payload));
  //     await _offlineQueue.markPersonalizationSynced(userId.toString());
  //     debugPrint('[Dashboard] Personalization published via MQTT ✓');
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Personalize data sent')),
  //     );
  //   } catch (e) {
  //     debugPrint('[Dashboard] Personalization publish failed: $e');
  //   }
  // }

  Future<void> _sendPersonalizeData() async {
    final userId = await getUserId();

    // This is the exact same payload structure your original code used
    final Map<String, dynamic> payload = {
      "userId": userId,
      "suspension": {
        "compressorActive": compressorActive ? 1 : 0,
        "compressorLevel": suspensionPercentNotifier.value.round(),
        "valveActive": valveActive ? 1 : 0,
      },
      "lumbar": {
        "compressorActive": lumbarCompressorActive ? 1 : 0,
        "compressorLevel": lumbarLevelNotifier.value,
        "valve1Active": valve1Active ? 1 : 0,
        "valve2Active": valve2Active ? 1 : 0,
      },
      "climate": {
        "heater1Active": heater1Active ? 1 : 0,
        "heater2Active": heater2Active ? 1 : 0,
        "fanOn": fanOn ? 1 : 0,
      },
      "timestamp": DateTime.now().toIso8601String(),
    };

    // Always save to OfflineQueueService (for personalization-specific sync)
    await _offlineQueue.savePersonalization(
      userId: userId.toString(),
      data: payload,
    );

    if (!_mqttService.connectionStatusNotifier.value) {
      debugPrint('[Dashboard] MQTT offline — personalization queued for sync');

      // Also log to BleLogService so it appears in the BLE batch on reconnect
      final deviceId = _bleService.connectedDevice?.remoteId.str ?? 'unknown';

      // This will automatically split personalization into individual commands
      await BleLogService.instance.logCommand(
        commandPayload: payload,
        deviceId: deviceId,
      );

      // Save to BleLogService personalization slot (pass Map, not JSON string)
      await BleLogService.instance.saveOfflinePersonalization(payload); // ← Fixed: pass payload directly, not jsonEncode(payload)

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'MQTT offline: personalization saved securely and will sync when connected.',
          ),
        ),
      );
      return;
    }

    // Online: publish immediately then clear dirty flag
    try {
      await _mqttService.publishMessage("seat/personalize", jsonEncode(payload));
      await _offlineQueue.markPersonalizationSynced(userId.toString());
      debugPrint('[Dashboard] Personalization published via MQTT ✓');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personalize data sent')),
      );
    } catch (e) {
      debugPrint('[Dashboard] Personalization publish failed: $e');
    }
  }

  Future<void> _publishSuspensionLevelFromDashboard() async {
    if (!_mqttService.connectionStatusNotifier.value) return;
    final userId = await getUserId();
    final val = suspensionPercentNotifier.value;
    final message = jsonEncode({
      "userId": userId,
      "value": val.round(),
      "timestamp": DateTime.now().toIso8601String(),
    });
    await _mqttService.publishMessage("seat/suspension/compressor1/adjustment", message);
  }

  Future<void> _publishLumbarLevelFromDashboard() async {
    if (!_mqttService.connectionStatusNotifier.value) return;
    final userId = await getUserId();
    final level = lumbarLevelNotifier.value;
    final message = jsonEncode({
      "userId": userId,
      "value": level,
      "timestamp": DateTime.now().toIso8601String(),
    });
    await _mqttService.publishMessage("seat/lumbar/compressor2/adjustment", message);
  }

  // ─── Personalization — FETCH ────────────────────────────────────────────────
  //
  // Tries API first (original behaviour).
  // Falls back to local secure storage when offline.

  // Future<void> _fetchPersonalizationData() async {
  //   String? accessToken = await getAccessToken();
  //   int? userId = await getUserId();
  //   String apiUrl = ApiConstants.getPersonalizationData;
  //
  //   if (userId == null || userId == 0) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Invalid user ID')),
  //     );
  //     return;
  //   }
  //
  //   // ── Try API (original behaviour) ────────────────────────────────────────
  //   try {
  //     final response = await http.get(Uri.parse('$apiUrl$userId'), headers: {
  //       'Authorization': 'Bearer $accessToken',
  //     });
  //
  //     if (response.statusCode == 200) {
  //       final data = json.decode(response.body);
  //       if (!mounted) return;
  //
  //       // Apply — original flat format from API
  //       setState(() {
  //         compressorActive = data['suspensionCompressorActive'] == 1;
  //         suspensionPercentNotifier.value = (data['suspensionCompressorLevel'] as int).toDouble();
  //         valveActive = data['suspensionValveActive'] == 1;
  //
  //         lumbarCompressorActive = data['lumbarCompressorActive'] == 1;
  //         valve1Active = data['lumbarValve1Active'] == 1;
  //         valve2Active = data['lumbarValve2Active'] == 1;
  //         lumbarLevelNotifier.value = data['lumbarCompressorLevel'] ?? 0;
  //
  //         heater1Active = data['climateHeater1Active'] == 1;
  //         heater2Active = data['climateHeater2Active'] == 1;
  //         fanOn = data['climateFanOn'] == 1;
  //       });
  //
  //       // Cache API response locally for offline use
  //       await _offlineQueue.savePersonalization(
  //         userId: userId.toString(),
  //         data: data,
  //       );
  //       await _offlineQueue.markPersonalizationSynced(userId.toString());
  //
  //       await _publishSuspensionLevelFromDashboard();
  //       await _publishLumbarLevelFromDashboard();
  //
  //       if (!mounted) return;
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(content: Text('Personalization data loaded')),
  //       );
  //       return;
  //     } else {
  //       if (!mounted) return;
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('Failed to fetch data: ${response.statusCode}')),
  //       );
  //     }
  //   } catch (e) {
  //     debugPrint('[Dashboard] API fetch failed: $e — checking local storage');
  //   }
  //
  //   // ── Offline fallback: load from secure storage ───────────────────────────
  //   final localData = await _offlineQueue.getPersonalization(userId.toString());
  //   if (localData != null) {
  //     _applyLocalPersonalization(localData);
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Loaded personalization from local storage (offline)')),
  //     );
  //   } else {
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('No personalization data available offline')),
  //     );
  //   }
  // }

  Future<void> _fetchPersonalizationData() async {
    String? accessToken = await getAccessToken();
    int? userId = await getUserId();
    String apiUrl = ApiConstants.getPersonalizationData;

    if (userId == null || userId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid user ID')),
      );
      return;
    }

    // ── Check connection status ────────────────────────────────────────────────
    final mqttConnected = _mqttService.connectionStatusNotifier.value;
    final bleConnected = _bleService.connectedDevice != null;

    // ── PRIORITY 1: MQTT connected → Load from server ─────────────────────────
    if (mqttConnected) {
      debugPrint('[Dashboard] MQTT connected → Loading personalization from server');
      return _fetchFromServer(accessToken, userId, apiUrl);
    }

    // ── PRIORITY 2: BLE connected → Load from local storage ───────────────────
    if (bleConnected) {
      debugPrint('[Dashboard] BLE connected (MQTT offline) → Loading from local storage');
      final localData = await _offlineQueue.getPersonalization(userId.toString());
      if (localData != null) {
        _applyLocalPersonalization(localData);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Loaded personalization from local storage (BLE mode)')),
        );
        return;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No local personalization data available')),
        );
        return;
      }
    }

    // ── PRIORITY 3: No connections → Show offline message ─────────────────────
    debugPrint('[Dashboard] No MQTT/BLE connection → Offline mode');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No connection available. Please connect MQTT or BLE first.'),
        duration: Duration(seconds: 4),
      ),
    );
  }

  /// Helper: Fetch from server (MQTT mode)
  Future<void> _fetchFromServer(String? accessToken, int userId, String apiUrl) async {
    try {
      final response = await http.get(
        Uri.parse('$apiUrl$userId'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (!mounted) return;

        // Apply server data
        setState(() {
          compressorActive = data['suspensionCompressorActive'] == 1;
          suspensionPercentNotifier.value = (data['suspensionCompressorLevel'] as int).toDouble();
          valveActive = data['suspensionValveActive'] == 1;

          lumbarCompressorActive = data['lumbarCompressorActive'] == 1;
          valve1Active = data['lumbarValve1Active'] == 1;
          valve2Active = data['lumbarValve2Active'] == 1;
          lumbarLevelNotifier.value = data['lumbarCompressorLevel'] ?? 0;

          heater1Active = data['climateHeater1Active'] == 1;
          heater2Active = data['climateHeater2Active'] == 1;
          fanOn = data['climateFanOn'] == 1;
        });

        // Cache for offline use
        await _offlineQueue.savePersonalization(
          userId: userId.toString(),
          data: data,
        );
        await _offlineQueue.markPersonalizationSynced(userId.toString());

        // Publish to seat
        await _publishSuspensionLevelFromDashboard();
        await _publishLumbarLevelFromDashboard();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Personalization loaded from server (MQTT)')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server fetch failed: ${response.statusCode}')),
        );
      }
    } catch (e) {
      debugPrint('[Dashboard] Server fetch error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Server error: $e')),
      );
    }
  }


  /// Applies locally stored personalization.
  /// Handles both nested format (saved by _sendPersonalizeData)
  /// and flat format (cached from API response).
  void _applyLocalPersonalization(Map<String, dynamic> data) {
    if (!mounted) return;
    setState(() {
      if (data.containsKey('suspension')) {
        // Nested format — saved by _sendPersonalizeData
        final s = data['suspension'] as Map<String, dynamic>;
        final l = data['lumbar'] as Map<String, dynamic>;
        final c = data['climate'] as Map<String, dynamic>;

        compressorActive = s['compressorActive'] == 1;
        suspensionPercentNotifier.value = (s['compressorLevel'] as num).toDouble();
        valveActive = s['valveActive'] == 1;

        lumbarCompressorActive = l['compressorActive'] == 1;
        lumbarLevelNotifier.value = (l['compressorLevel'] as num).toInt();
        valve1Active = l['valve1Active'] == 1;
        valve2Active = l['valve2Active'] == 1;

        heater1Active = c['heater1Active'] == 1;
        heater2Active = c['heater2Active'] == 1;
        fanOn = c['fanOn'] == 1;
      } else {
        // Flat format — cached from API
        compressorActive = data['suspensionCompressorActive'] == 1;
        suspensionPercentNotifier.value =
            ((data['suspensionCompressorLevel'] ?? 0) as num).toDouble();
        valveActive = data['suspensionValveActive'] == 1;

        lumbarCompressorActive = data['lumbarCompressorActive'] == 1;
        valve1Active = data['lumbarValve1Active'] == 1;
        valve2Active = data['lumbarValve2Active'] == 1;
        lumbarLevelNotifier.value = data['lumbarCompressorLevel'] ?? 0;

        heater1Active = data['climateHeater1Active'] == 1;
        heater2Active = data['climateHeater2Active'] == 1;
        fanOn = data['climateFanOn'] == 1;
      }
    });
  }

  // ─── Settings change detection (unchanged) ──────────────────────────────────

  Future<bool> hasSettingsChanged(Map<String, dynamic> currentSettings) async {
    final prefs = await SharedPreferences.getInstance();
    bool changed = false;
    if ((prefs.getBool('lumbarCompressorActive') ?? false) != currentSettings['lumbarCompressorActive']) changed = true;
    else if ((prefs.getBool('valve1Active') ?? false) != currentSettings['valve1Active']) changed = true;
    else if ((prefs.getBool('valve2Active') ?? false) != currentSettings['valve2Active']) changed = true;
    else if ((prefs.getBool('heater1Active') ?? false) != currentSettings['heater1Active']) changed = true;
    else if ((prefs.getBool('heater2Active') ?? false) != currentSettings['heater2Active']) changed = true;
    else if ((prefs.getBool('fanOn') ?? false) != currentSettings['fanOn']) changed = true;
    else if ((prefs.getBool('compressorActive') ?? false) != currentSettings['compressorActive']) changed = true;
    else if ((prefs.getBool('valveActive') ?? false) != currentSettings['valveActive']) changed = true;
    else if ((prefs.getDouble('suspensionCompressorLevel') ?? 0) != currentSettings['suspensionCompressorLevel']) changed = true;
    else if ((prefs.getInt('lumbarCompressorLevel') ?? 0) != currentSettings['lumbarCompressorLevel']) changed = true;
    return changed;
  }

  Future<bool> showPersonalizeDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Personalize Settings?'),
        content: Wrap(
          children: const [
            Text('Would you like to personalize your current seat settings?'),
            SizedBox(height: 12),
            Text(
              'This will save your preference locally and send the data to your seat controller.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.redAccent)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, Personalize'),
          ),
        ],
      ),
    ) ?? false;
  }

  Future<void> saveChangedSettings(Map<String, dynamic> currentSettings) async {
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getBool('lumbarCompressorActive') ?? false) != currentSettings['lumbarCompressorActive'])
      await prefs.setBool('lumbarCompressorActive', currentSettings['lumbarCompressorActive']);
    if ((prefs.getBool('valve1Active') ?? false) != currentSettings['valve1Active'])
      await prefs.setBool('valve1Active', currentSettings['valve1Active']);
    if ((prefs.getBool('valve2Active') ?? false) != currentSettings['valve2Active'])
      await prefs.setBool('valve2Active', currentSettings['valve2Active']);
    if ((prefs.getBool('heater1Active') ?? false) != currentSettings['heater1Active'])
      await prefs.setBool('heater1Active', currentSettings['heater1Active']);
    if ((prefs.getBool('heater2Active') ?? false) != currentSettings['heater2Active'])
      await prefs.setBool('heater2Active', currentSettings['heater2Active']);
    if ((prefs.getBool('fanOn') ?? false) != currentSettings['fanOn'])
      await prefs.setBool('fanOn', currentSettings['fanOn']);
    if ((prefs.getBool('compressorActive') ?? false) != currentSettings['compressorActive'])
      await prefs.setBool('compressorActive', currentSettings['compressorActive']);
    if ((prefs.getBool('valveActive') ?? false) != currentSettings['valveActive'])
      await prefs.setBool('valveActive', currentSettings['valveActive']);
    if ((prefs.getDouble('suspensionCompressorLevel') ?? 0) != currentSettings['suspensionCompressorLevel'])
      await prefs.setDouble('suspensionCompressorLevel', currentSettings['suspensionCompressorLevel']);
    if ((prefs.getInt('lumbarCompressorLevel') ?? 0) != currentSettings['lumbarCompressorLevel'])
      await prefs.setInt('lumbarCompressorLevel', currentSettings['lumbarCompressorLevel']);
  }

  Future<void> _onTabChange(int newIndex) async {
    final currentSettings = {
      'lumbarCompressorActive': lumbarCompressorActive,
      'valve1Active': valve1Active,
      'valve2Active': valve2Active,
      'heater1Active': heater1Active,
      'heater2Active': heater2Active,
      'fanOn': fanOn,
      'compressorActive': compressorActive,
      'valveActive': valveActive,
      'suspensionCompressorLevel': suspensionPercentNotifier.value,
      'lumbarCompressorLevel': lumbarLevelNotifier.value,
    };
    final changed = await hasSettingsChanged(currentSettings);
    if (changed) {
      final personalize = await showPersonalizeDialog(context);
      if (personalize) {
        await saveChangedSettings(currentSettings);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Personalization saved locally')),
        );
      }
    }
    setState(() { _currentIndex = newIndex; });
  }

  Future<bool> _showLogoutPersonalizeDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Personalize Before Logout?'),
        content: Wrap(
          children: const [
            Text('Would you like to personalize your current seat settings before logging out?'),
            SizedBox(height: 12),
            Text(
              'Sending personalized data to server for immediate loading on next login',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No, Logout', style: TextStyle(color: Colors.redAccent)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, Personalize'),
          ),
        ],
      ),
    ) ?? false;
  }

  // ─── Stroke + Comfort (unchanged) ──────────────────────────────────────────
  //
  // Future<void> _fetchStrokeData() async {
  //   String? accessToken = await getAccessToken();
  //   int? userId = await getUserId();
  //   String apiUrl = ApiConstants.getStrokeCount;
  //   if (userId == null || userId == 0) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(content: Text('Invalid user ID')),
  //     );
  //     return;
  //   }
  //   try {
  //     final response = await http.get(Uri.parse('$apiUrl$userId'), headers: {
  //       'Authorization': 'Bearer $accessToken',
  //     });
  //     if (response.statusCode == 200) {
  //       final List<dynamic> data = json.decode(response.body);
  //       final List<StrokeComponent> fetchedList =
  //       data.map((json) => StrokeComponent.fromJson(json)).toList();
  //       int strokeSum = 0;
  //       for (var item in data) { strokeSum += item['strokes'] as int; }
  //       if (!mounted) return;
  //       setState(() {
  //         strokeComponents = fetchedList;
  //         totalStrokeCount = strokeSum;
  //       });
  //     } else {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text('Failed to fetch stroke data: ${response.statusCode}')),
  //       );
  //     }
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text('Error fetching stroke data: $e')),
  //     );
  //   }
  // }
  //
  // Future<void> _fetchComfortIndex() async {
  //   String? accessToken = await getAccessToken();
  //   int? userId = await getUserId();
  //   String apiUrl = ApiConstants.getComfortIndex;
  //   if (userId == null || userId == 0) return;
  //   try {
  //     final response = await http.get(Uri.parse('$apiUrl$userId'), headers: {
  //       'Authorization': 'Bearer $accessToken',
  //     });
  //     if (response.statusCode == 200) {
  //       final Map<String, dynamic> data = json.decode(response.body);
  //       if (!mounted) return;
  //       setState(() {
  //         comfortScore = data['comfortScore'] ?? 0;
  //         comfortIndex = (data['comfortIndex'] ?? 0.0).toDouble();
  //         comfortStatus = data['status'] ?? 'Unknown';
  //       });
  //     } else {
  //       debugPrint('Failed to fetch comfort data: ${response.statusCode}');
  //     }
  //   } catch (e) {
  //     debugPrint('Error fetching comfort data: $e');
  //   }
  // }


  Future<void> _fetchStrokeData() async {
    String? accessToken = await getAccessToken();
    int? userId = await getUserId();
    String apiUrl = ApiConstants.getStrokeCount;

    if (userId == null || userId == 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid user ID')),
        );
      }
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('$apiUrl$userId'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<StrokeComponent> fetchedList =
        data.map((json) => StrokeComponent.fromJson(json)).toList();

        int strokeSum = 0;
        for (var item in data) {
          strokeSum += item['strokes'] as int;
        }

        if (!mounted) return;
        setState(() {
          strokeComponents = fetchedList;
          totalStrokeCount = strokeSum;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to fetch stroke data: ${response.statusCode}')),
          );
        }
      }
    } catch (e) {
      // Clean network error handling - NO noisy debugPrint for connection issues
      final String errorMsg = e.toString().toLowerCase();

      if (errorMsg.contains('socketexception') ||
          errorMsg.contains('connection failed') ||
          errorMsg.contains('network is unreachable') ||
          errorMsg.contains('clientexception')) {

        // Only show user-friendly message, no raw error in terminal
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Server is not connected. Please check your internet connection.'),
              backgroundColor: Colors.redAccent,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
      else {
        // For unexpected errors, still log them
        debugPrint('Unexpected error fetching stroke data: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error fetching stroke data')),
          );
        }
      }
    }
  }

  Future<void> _fetchComfortIndex() async {
    String? accessToken = await getAccessToken();
    int? userId = await getUserId();
    String apiUrl = ApiConstants.getComfortIndex;

    if (userId == null || userId == 0) return;

    try {
      final response = await http.get(
        Uri.parse('$apiUrl$userId'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (!mounted) return;

        setState(() {
          comfortScore = data['comfortScore'] ?? 0;
          comfortIndex = (data['comfortIndex'] ?? 0.0).toDouble();
          comfortStatus = data['status'] ?? 'Unknown';
        });
      } else {
        debugPrint('Failed to fetch comfort data: ${response.statusCode}');
      }
    } catch (e) {
      final String errorMsg = e.toString().toLowerCase();

      if (errorMsg.contains('socketexception') ||
          errorMsg.contains('connection failed') ||
          errorMsg.contains('network is unreachable') ||
          errorMsg.contains('clientexception')) {

        // Clean message for network issues - no raw error printed in terminal
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Server is not connected. Please check your internet connection.'),
              backgroundColor: Colors.redAccent,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
      else {
        // Unexpected errors only
        debugPrint('Unexpected error fetching comfort data: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error fetching comfort data')),
          );
        }
      }
    }
  }
  // ─── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mqttService.connectionStatusNotifier.removeListener(_updateConnectionStatus);
    _syncService.detach();
    _mqttService.dispose();
    suspensionPercentNotifier.dispose();
    lumbarLevelNotifier.dispose();
    SeatDataService.instance.bleGatewayStatusNotifier
        .addListener(_onBleGatewayStatusChanged);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reconnectMqtt();
  }

  // ─── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = _themeMode == ThemeMode.dark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final mqttConnected = _mqttService.connectionStatusNotifier.value;

    final List<Widget> _screens = [
      _DashboardMain(
        isDark: isDark,
        systemOnline: systemOnline,
        suspensionPercentNotifier: suspensionPercentNotifier,
        lumbarCompressorActive: lumbarCompressorActive,
        valve1Active: valve1Active,
        valve2Active: valve2Active,
        heater1Active: heater1Active,
        heater2Active: heater2Active,
        fanOn: fanOn,
        textColor: textColor,
        mqttConnected: mqttConnected,
        strokeCount: strokeCount,
        seatOccupied: seatOccupied,
        seatHeight: seatHeight,
        userName: userName ?? 'User',
        compressorActive: compressorActive,
        valveActive: valveActive,
        totalStrokeCount: totalStrokeCount,
        strokeComponents: strokeComponents,
        ecu1on: ecu1on,
        ecu2on: ecu2on,
        lumbarLevelNotifier: lumbarLevelNotifier,
        comfortScore: comfortScore,
        bluetoothService: _bleService,
      ),
      SuspensionScreen(
        isDark: isDark,
        initialCompressorLevel: suspensionPercentNotifier.value,
        initialValveLevel: 0,
        mqttConnected: mqttConnected,
        mqttService: _mqttService,
        suspensionPercentNotifier: suspensionPercentNotifier,
        distanceNotifier: _seat.seatHeightNotifier,
        compressorActive: compressorActive,
        valveActive: valveActive,
        onCompressorStatusChanged: (val) => setState(() => compressorActive = val),
        onValveStatusChanged: (val) => setState(() => valveActive = val),
        bluetoothService: _bleService,
      ),
      LumbarScreen(
        isDark: isDark,
        initialPressure: 30,
        mqttConnected: mqttConnected,
        mqttService: _mqttService,
        lumbarCompressorActive: lumbarCompressorActive,
        valve1Active: valve1Active,
        valve2Active: valve2Active,
        lumbarLevelNotifier: lumbarLevelNotifier,
        onLumbarCompressorToggle: (v) => setState(() => lumbarCompressorActive = v),
        onValve1Toggle: (v) => setState(() => valve1Active = v),
        onValve2Toggle: (v) => setState(() => valve2Active = v),
        bluetoothService: _bleService,

      ),
      ClimateScreen(
        isDark: isDark,
        cabinTemp: 20.2,
        targetTemp: 22,
        heaterFront: heater1Active,
        heaterRear: heater2Active,
        fanOn: fanOn,
        mqttConnected: mqttConnected,
        mqttService: _mqttService,
        bluetoothService: _bleService,
        onHeater1Toggle: (v) => setState(() => heater1Active = v),
        onHeater2Toggle: (v) => setState(() => heater2Active = v),
        onFanToggle: (v) => setState(() => fanOn = v),
      ),
      VoiceAssistantScreen(
        isDark: isDark,
        mqttService: _mqttService,
        mqttConnected: mqttConnected,
        heater1Active: heater1Active,
        heater2Active: heater2Active,
        fanOn: fanOn,
        onHeater1Toggle: (val) => setState(() => heater1Active = val),
        onHeater2Toggle: (val) => setState(() => heater2Active = val),
        onFanToggle: (val) => setState(() => fanOn = val),
        lumbarCompressorActive: lumbarCompressorActive,
        valve1Active: valve1Active,
        valve2Active: valve2Active,
        lumbarLevelNotifier: lumbarLevelNotifier,
        onLumbarCompressorToggle: (val) => setState(() => lumbarCompressorActive = val),
        onValve1Toggle: (val) => setState(() => valve1Active = val),
        onValve2Toggle: (val) => setState(() => valve2Active = val),
        bluetoothService: _bleService,
      ),
    ];

    return Theme(
      data: isDark ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF0C2438) : Colors.blueAccent,
          title: const Text('SmartSeat '),
          actions: [
            Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Colors.white),
            Switch(
              value: !isDark,
              onChanged: (value) => setState(() {
                _themeMode = value ? ThemeMode.light : ThemeMode.dark;
              }),
              activeColor: Colors.yellow,
              inactiveThumbColor: Colors.blueGrey,
              inactiveTrackColor: Colors.grey.shade600,
            ),
            IconButton(
              icon: const Icon(Icons.bluetooth),
              tooltip: 'Bluetooth Scanner',
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => const CompleteBluetoothScanner(),
                ));
              },
            ),
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Profile',
              onPressed: () {
                if (userName == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('User data not loaded yet')),
                  );
                  return;
                }
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => const UserProfileScreen(),
                ));
              },
            ),
            IconButton(
              icon: const Icon(Icons.save),
              tooltip: 'Personalize',
              onPressed: _sendPersonalizeData,
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () async {
                final personalizeBeforeLogout = await _showLogoutPersonalizeDialog(context);
                if (personalizeBeforeLogout) {
                  await _sendPersonalizeData();
                }

                final userId = await getUserId();
                final logoutMessage = jsonEncode({
                  "userId": userId,
                  "value": 1,
                  "timestamp": DateTime.now().toIso8601String(),
                });

                await _mqttService.publishMessage("seat/logout", logoutMessage);
                await _bleService.disconnect();

                // Soft logout — secure storage preserved (PIN, tokens, BLE queue)
                final auth = AuthService();
                await auth.logoutUser(userId.toString());

                // ── Clear ONLY session keys from SharedPreferences ────────────
                // DO NOT call prefs.clear() — on some Android versions that also
                // wipes EncryptedSharedPreferences which backs flutter_secure_storage
                // when encryptedSharedPreferences:true is set anywhere.
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('accessToken');
                await prefs.remove('role');
                await prefs.remove('userId');
                await prefs.remove('expirationDateTime');
                // Settings keys
                await prefs.remove('lumbarCompressorActive');
                await prefs.remove('valve1Active');
                await prefs.remove('valve2Active');
                await prefs.remove('heater1Active');
                await prefs.remove('heater2Active');
                await prefs.remove('fanOn');
                await prefs.remove('compressorActive');
                await prefs.remove('valveActive');
                await prefs.remove('suspensionCompressorLevel');
                await prefs.remove('lumbarCompressorLevel');
                // BLE device prefs
                await prefs.remove('last_connected_device_mac');
                await prefs.remove('last_connected_device_name');
                debugPrint('[Logout] Session prefs cleared. '
                    'Secure storage (PIN/tokens/BLE logs) preserved.');

                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const SplashScreen()),
                      (route) => false,
                );
              },
            ),
          ],
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: CustomBottomNav(
          currentIndex: _currentIndex,
          onTap: _onTabChange,
          isDark: isDark,
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _fetchPersonalizationData,
          tooltip: 'Load Personalization',
          backgroundColor: Colors.blueAccent,
          child: Icon(Icons.download, color: isDark ? Colors.white : Colors.black),
        ),
      ),
    );
  }
}

// ─── _DashboardMain (identical to your original) ────────────────────────────

class _DashboardMain extends StatelessWidget {
  final bool isDark;
  final bool systemOnline;
  final ValueNotifier<double> suspensionPercentNotifier;
  final bool lumbarCompressorActive;
  final bool valve1Active;
  final bool valve2Active;
  final bool heater1Active;
  final bool heater2Active;
  final bool fanOn;
  final bool mqttConnected;
  final Color textColor;
  final int strokeCount;
  final bool seatOccupied;
  final double seatHeight;
  final String userName;
  final bool compressorActive;
  final bool valveActive;
  final List<StrokeComponent> strokeComponents;
  final int totalStrokeCount;
  final bool ecu1on;
  final bool ecu2on;
  final ValueNotifier<int> lumbarLevelNotifier;
  final int comfortScore;
  final BLEService bluetoothService;

  const _DashboardMain({
    required this.isDark,
    required this.systemOnline,
    required this.suspensionPercentNotifier,
    required this.lumbarCompressorActive,
    required this.valve1Active,
    required this.valve2Active,
    required this.heater1Active,
    required this.heater2Active,
    required this.fanOn,
    required this.mqttConnected,
    required this.textColor,
    required this.strokeCount,
    required this.seatOccupied,
    required this.seatHeight,
    required this.userName,
    required this.compressorActive,
    required this.valveActive,
    required this.totalStrokeCount,
    required this.strokeComponents,
    required this.ecu2on,
    required this.ecu1on,
    required this.lumbarLevelNotifier,
    required this.comfortScore,
    required this.bluetoothService,
    Key? key,
  }) : super(key: key);

  String suspensionStatus() {
    final compressor = compressorActive ? 'ON' : 'OFF';
    final valve = valveActive ? 'ON' : 'OFF';
    return 'Seat Height: ${seatHeight.toStringAsFixed(1)} mm\nCompressor: $compressor\nValve: $valve';
  }

  String lumbarStatus() {
    final compressor = lumbarCompressorActive ? 'ON' : 'OFF';
    final valve1 = valve1Active ? 'ON' : 'OFF';
    final valve2 = valve2Active ? 'ON' : 'OFF';
    final level = lumbarLevelNotifier.value;
    return 'Compressor: $compressor\nValve 1: $valve1\nValve 2: $valve2\nLevel: $level';
  }

  String climateStatus() {
    final h1 = heater1Active ? 'ON' : 'OFF';
    final h2 = heater2Active ? 'ON' : 'OFF';
    final fan = fanOn ? 'ON' : 'OFF';
    return 'Heater 1: $h1\nHeater 2: $h2\nFan: $fan';
  }

  String seatSensorStatus() {
    final occupancy = seatOccupied ? 'Occupied' : 'Empty';
    final height = '${seatHeight.toStringAsFixed(1)} mm';
    return ' Seat Occupancy: $occupancy\n Height: $height';
  }

  String seatECUStatus() {
    final hw1ecu = ecu1on ? 'Connected' : 'Disconnected';
    final hw2ecu = ecu2on ? 'Connected' : 'Disconnected';
    return ' ECU 1: $hw1ecu\n ECU 2: $hw2ecu';
  }

  String getComfortLabel() {
    switch (comfortScore) {
      case 5: return 'IDEAL_COMFORT';
      case 4: return 'COMFORTABLE';
      case 3: return 'ADJUSTING';
      case 2: return 'UNSTABLE';
      case 1: return 'DISCOMFORT';
      default: return 'UNKNOWN';
    }
  }

  Color getComfortColor(bool isDark) {
    switch (comfortScore) {
      case 5: return isDark ? Colors.green : Colors.green.shade900;
      case 4: return isDark ? Colors.lightGreen : Colors.lightGreen.shade900;
      case 3: return isDark ? Colors.orange : Colors.orange.shade900;
      case 2: return isDark ? Colors.deepOrange : Colors.deepOrange.shade900;
      case 1: return isDark ? Colors.red : Colors.red.shade900;
      default: return isDark ? Colors.grey : Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uniformHeight = 180.0;

    String connectionLabel;
    Color connectionColor;
    IconData connectionIcon;

    if (mqttConnected) {
      connectionLabel = "Server Connected";
      connectionColor = isDark ? Colors.greenAccent : Colors.green.shade900;
      connectionIcon = Icons.wifi;
    } else if (bluetoothService.connectionState == BluetoothConnectionState.connected) {
      connectionLabel = "Bluetooth Connected";
      connectionColor = isDark ? Colors.blueAccent : Colors.blue.shade900;
      connectionIcon = Icons.bluetooth_connected;
    } else {
      connectionLabel = "Offline Mode";
      connectionColor = isDark ? Colors.orangeAccent : Colors.orange.shade900;
      connectionIcon = Icons.wifi_off;
    }

    return Container(
      width: double.infinity,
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
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await (context.findAncestorStateOfType<_DashboardScreenState>()?._fetchStrokeData());
            await (context.findAncestorStateOfType<_DashboardScreenState>()?._fetchComfortIndex());
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 80),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with User and connection status
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white12 : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: Colors.blueAccent,
                                child: Text(
                                  userName.isNotEmpty ? userName.substring(0, 2).toUpperCase() : 'U',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  userName,
                                  style: TextStyle(
                                      color: textColor, fontWeight: FontWeight.w600, fontSize: 16),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: connectionColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Row(
                          children: [
                            Icon(
                              mqttConnected
                                  ? Icons.wifi
                                  : (bluetoothService.connectionState == BluetoothConnectionState.connected
                                  ? Icons.bluetooth_connected
                                  : Icons.phonelink_off),
                              color: Colors.white,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              connectionLabel,
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Comfort Index
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: getComfortColor(isDark),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.favorite, color: Colors.white, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                'Comfort: ${getComfortLabel()}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: uniformHeight,
                              child: StatCard(
                                title: 'Seat Sensor',
                                value: seatSensorStatus(),
                                icon: Icons.event_seat,
                                isDark: isDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: uniformHeight,
                              child: StatCard(
                                title: 'Suspension',
                                value: suspensionStatus(),
                                icon: Icons.sync_alt,
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: uniformHeight,
                              child: StatCard(
                                title: 'Lumbar',
                                value: lumbarStatus(),
                                icon: Icons.event_seat,
                                isDark: isDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: uniformHeight,
                              child: StatCard(
                                title: 'Climate',
                                value: climateStatus(),
                                icon: Icons.local_fire_department_outlined,
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: StatCard(
                          title: 'Count of Strokes',
                          value: totalStrokeCount.toString(),
                          icon: Icons.speed,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      StatCardList(
                        title: 'Stroke Components',
                        items: strokeComponents,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              title: 'Hardware ECU Status',
                              value: seatECUStatus(),
                              icon: Icons.adb,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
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