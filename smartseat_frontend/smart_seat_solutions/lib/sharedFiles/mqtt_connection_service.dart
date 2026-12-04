//
//
//
//
//
//
//
//
// import 'package:mqtt_client/mqtt_client.dart';
// import 'package:mqtt_client/mqtt_server_client.dart';
// import 'package:flutter/foundation.dart';
//
// class MQTTService {
//   // final String broker = '13.203.253.8';
//   // final String username = 'npm';
//   // final String password = 'admin123';
//
//   //   final String broker = '65.0.40.236';
//   //
//   // final String username = 'mqttuser';
//   // final String password = 'Admin@123';
//
//
//   final String broker = '172.25.10.163';
//   final String username = 'Fotacontroller';
//   final String password = 'Fotademo';
//
//   late MqttServerClient client;
//   final ValueNotifier<bool> connectionStatusNotifier = ValueNotifier(false);
//
//   bool get isConnected => connectionStatusNotifier.value;
//
//   // Debounce flag
//   bool reconnecting = false;
//
//   // Notifiers for seat height and occupancy
//   final ValueNotifier<double> seatHeightNotifier = ValueNotifier(0);
//   final ValueNotifier<bool> seatOccupancyNotifier = ValueNotifier(false);
//   final ValueNotifier<bool> hw1EcuNotifier = ValueNotifier(false);
//   final ValueNotifier<bool> hw2EcuNotifier = ValueNotifier(false);
//
//   /// This is For Feedback from the Gateway  ///
//   final ValueNotifier<bool> suspensionCompressorNotifier = ValueNotifier(false);
//   final ValueNotifier<bool> suspensionValveNotifier = ValueNotifier(false);
//
//   final ValueNotifier<bool> lumbarCompressorNotifier = ValueNotifier(false);
//   final ValueNotifier<bool> lumbarValve2Notifier = ValueNotifier(false);
//   final ValueNotifier<bool> lumbarValve3Notifier = ValueNotifier(false);
//
//   Future<bool> initialize() async {
//     try {
//       client = MqttServerClient.withPort(broker, '', 1883);
//       client.logging(on: true);
//       client.keepAlivePeriod = 60;
//       client.onDisconnected = () {
//         connectionStatusNotifier.value = false;
//         if (!reconnecting) {
//           reconnecting = true;
//           Future.delayed(const Duration(seconds: 3), () async {
//             reconnecting = false;
//             await reconnect();
//           });
//         }
//       };
//
//       final String clientId = 'flutter_client_${DateTime.now().millisecondsSinceEpoch}';
//       final connMessage = MqttConnectMessage()
//           .authenticateAs(username, password)
//           .withClientIdentifier(clientId)
//           .startClean();
//       client.connectionMessage = connMessage;
//
//       final connectionStatus = await client.connect();
//       if (connectionStatus?.state == MqttConnectionState.connected) {
//         connectionStatusNotifier.value = true;
//
//         // Subscribe to required topics
//         subscribeToTopic('seat/Height');
//
//         // FIXED: Subscribe to the correct feedback topics
//         subscribeToTopic('seat/feedback/suspension/compressor1');
//         subscribeToTopic('seat/feedback/suspension/valve1');
//         subscribeToTopic('seat/feedback/lumbar/compressor2');
//         subscribeToTopic('seat/feedback/lumbar/valve2');
//         subscribeToTopic('seat/feedback/lumbar/valve3');
//
//         client.updates?.listen((List<MqttReceivedMessage<MqttMessage>> events) {
//           for (var event in events) {
//             final topic = event.topic;
//             final payload = event.payload as MqttPublishMessage;
//             final message = MqttPublishPayload.bytesToStringAsString(payload.payload.message);
//             if (kDebugMode) print('MQTT Message received on $topic: $message');
//
//             if (topic == 'seat/Height') {
//               // Check for height pattern D:<value>
//               final heightMatch = RegExp(r'D:(\d+(\.\d+)?)').firstMatch(message);
//               if (heightMatch != null) {
//                 final value = double.tryParse(heightMatch.group(1) ?? '0') ?? 0;
//                 seatHeightNotifier.value = value;
//                 continue;
//               }
//
//               // Check for occupancy pattern O:0 or O:1
//               final occupancyMatch = RegExp(r'O:(\d)').firstMatch(message);
//               if (occupancyMatch != null) {
//                 final occupied = occupancyMatch.group(1) == '1';
//                 seatOccupancyNotifier.value = occupied;
//               }
//
//               final hw1EcuStatus = RegExp(r'HW1:(\d)').firstMatch(message);
//               if (hw1EcuStatus != null) {
//                 final hw1Status = hw1EcuStatus.group(1) == '1';
//                 hw1EcuNotifier.value = hw1Status;
//               }
//
//               final hw2EcuStatus = RegExp(r'HW2:(\d)').firstMatch(message);
//               if (hw2EcuStatus != null) {
//                 final hw2Status = hw2EcuStatus.group(1) == '1';
//                 hw2EcuNotifier.value = hw2Status;
//               }
//             }
//
//             // Handle feedback messages - set to false when receiving '0'
//             switch (topic) {
//               case 'seat/feedback/suspension/compressor1':
//                 if (message.trim() == '0') {
//                   // Force notification by toggling
//                   suspensionCompressorNotifier.value = true; // Temporary change
//                   suspensionCompressorNotifier.value = false; // Set to actual value
//                   if (kDebugMode) print('Suspension Compressor turned OFF via feedback');
//                 }
//                 break;
//
//               case 'seat/feedback/suspension/valve1':
//                 if (message.trim() == '0') {
//                   // Force notification by toggling
//                   suspensionValveNotifier.value = true; // Temporary change
//                   suspensionValveNotifier.value = false; // Set to actual value
//                   if (kDebugMode) print('Suspension Valve turned OFF via feedback');
//                 }
//                 break;
//
//               case 'seat/feedback/lumbar/compressor2':
//                 if (message.trim() == '0') {
//                   lumbarCompressorNotifier.value = true;
//                   lumbarCompressorNotifier.value = false;
//
//                   if (kDebugMode) print('Lumbar Compressor turned OFF via feedback');
//                 }
//                 break;
//
//               case 'seat/feedback/lumbar/valve2':
//                 if (message.trim() == '0') {
//                   lumbarValve2Notifier.value = true;
//                   lumbarValve2Notifier.value = false;
//                   if (kDebugMode) print('Lumbar Valve2 turned OFF via feedback');
//                 }
//                 break;
//
//               case 'seat/feedback/lumbar/valve3':
//                 if (message.trim() == '0') {
//                   lumbarValve3Notifier.value = true;
//                   lumbarValve3Notifier.value = false;
//                   if (kDebugMode) print('Lumbar Valve3 turned OFF via feedback');
//                 }
//                 break;
//             }
//           }
//         });
//
//         return true;
//       }
//       connectionStatusNotifier.value = false;
//       return false;
//     } catch (e) {
//       connectionStatusNotifier.value = false;
//       try {
//         client.disconnect();
//       } catch (_) {}
//       return false;
//     }
//   }
//
//   void subscribeToTopic(String topic) {
//     if (isConnected) {
//       client.subscribe(topic, MqttQos.atMostOnce);
//       if (kDebugMode) print('Subscribed to topic: $topic');
//     }
//   }
//
//   Future<bool> publishMessage(String topic, String message) async {
//     try {
//       if (client.connectionStatus?.state == MqttConnectionState.connected) {
//         final builder = MqttClientPayloadBuilder();
//         builder.addString(message);
//         client.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);
//         return true;
//       }
//       connectionStatusNotifier.value = false;
//       return false;
//     } catch (e) {
//       connectionStatusNotifier.value = false;
//       return false;
//     }
//   }
//
//   Future<void> reconnect() async {
//     if (isConnected) return;
//     try {
//       await Future.delayed(const Duration(seconds: 3));
//       await initialize();
//     } catch (_) {}
//   }
//
//   Future<void> dispose() async {
//     try {
//       connectionStatusNotifier.value = false;
//       client.disconnect();
//       if (kDebugMode) print('MQTT Client disconnected');
//     } catch (e) {
//       if (kDebugMode) print('MQTT Disconnect Error: $e');
//     }
//   }
// }


// lib/services/mqtt_service.dart  (updated)
//
// Changes from original:
//  • All ValueNotifiers REMOVED — they now live in SeatDataService.
//  • incoming messages call SeatDataService.instance.dispatch(topic, value)
//  • connectionStatusNotifier stays here (it's transport-level, not seat-data)
//
// No changes needed in DashboardScreen for connection wiring —
// just read notifiers from SeatDataService instead of MQTTService.

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_seat_solutions/Services/seatDataService.dart';


class MQTTService {
  final String broker  = '172.25.10.163';
  final String username = 'Fotacontroller';
  final String password = 'Fotademo';

  // final String broker = '13.203.40.2';
  //
  // final String username = 'mqttuser';
  // final String password = 'Admin@123';

  late MqttServerClient client;

  /// Transport-level connection flag — UI can still listen to this for the
  /// connection indicator icon. Does NOT duplicate seat sensor state.
  final ValueNotifier<bool> connectionStatusNotifier = ValueNotifier(false);

  bool get isConnected => connectionStatusNotifier.value;
  bool _reconnecting = false;

  Future<bool> initialize() async {
    try {
      client = MqttServerClient.withPort(broker, '', 1883);
      client.logging(on: kDebugMode);
      client.keepAlivePeriod = 60;

      client.onDisconnected = () {
        connectionStatusNotifier.value = false;
        if (!_reconnecting) {
          _reconnecting = true;
          Future.delayed(const Duration(seconds: 3), () async {
            _reconnecting = false;
            await reconnect();
          });
        }
      };

      final clientId = 'flutter_client_${DateTime.now().millisecondsSinceEpoch}';
      client.connectionMessage = MqttConnectMessage()
          .authenticateAs(username, password)
          .withClientIdentifier(clientId)
          .startClean();

      final status = await client.connect();
      if (status?.state == MqttConnectionState.connected) {
        connectionStatusNotifier.value = true;

        _subscribeToTopic('seat/Height');
        _subscribeToTopic('seat/feedback/suspension/compressor1');
        _subscribeToTopic('seat/feedback/suspension/valve1');
        _subscribeToTopic('seat/feedback/lumbar/compressor2');
        _subscribeToTopic('seat/feedback/lumbar/valve2');
        _subscribeToTopic('seat/feedback/lumbar/valve3');
        _subscribeToTopic('seat/mqtt/status');

        client.updates?.listen(_onMessage);
        return true;
      }

      connectionStatusNotifier.value = false;
      return false;
    } catch (e) {
      connectionStatusNotifier.value = false;
      try { client.disconnect(); } catch (_) {}
      return false;
    }
  }

  // ── Message handler ────────────────────────────────────────────────────────

  void _onMessage(List<MqttReceivedMessage<MqttMessage>> events) {
    for (final event in events) {
      final topic   = event.topic;
      final payload = event.payload as MqttPublishMessage;
      final message = MqttPublishPayload.bytesToStringAsString(
          payload.payload.message);

      if (kDebugMode) debugPrint('[MQTT] $topic → $message');

      // Delegate all state changes to the shared service.
      SeatDataService.instance.dispatch(topic, message);
    }
  }

  // ── Subscription helpers ───────────────────────────────────────────────────

  void _subscribeToTopic(String topic) {
    if (isConnected) {
      client.subscribe(topic, MqttQos.atMostOnce);
      if (kDebugMode) debugPrint('[MQTT] Subscribed: $topic');
    }
  }

  // Keep public version for external callers (e.g. MqttSyncService).
  void subscribeToTopic(String topic) => _subscribeToTopic(topic);

  // ── Publish ────────────────────────────────────────────────────────────────

  Future<bool> publishMessage(String topic, String message) async {
    try {
      if (client.connectionStatus?.state == MqttConnectionState.connected) {
        final builder = MqttClientPayloadBuilder()..addString(message);
        client.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);
        return true;
      }
      connectionStatusNotifier.value = false;
      return false;
    } catch (e) {
      connectionStatusNotifier.value = false;
      return false;
    }
  }

  // ── Reconnect / dispose ────────────────────────────────────────────────────

  Future<void> reconnect() async {
    if (isConnected) return;
    try {
      await Future.delayed(const Duration(seconds: 3));
      await initialize();
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      connectionStatusNotifier.value = false;
      client.disconnect();
      if (kDebugMode) debugPrint('[MQTT] Disconnected');
    } catch (e) {
      if (kDebugMode) debugPrint('[MQTT] Disconnect error: $e');
    }
  }
}