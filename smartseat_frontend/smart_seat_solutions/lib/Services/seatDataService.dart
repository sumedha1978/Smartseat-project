// // lib/services/seat_data_service.dart
// //
// // ═══════════════════════════════════════════════════════════════════════════════
// //  SeatDataService  —  SINGLE SOURCE OF TRUTH
// // ═══════════════════════════════════════════════════════════════════════════════
// //
// //  ALL ValueNotifiers for seat state live here.
// //  Both MQTTService and BLEService feed into this service.
// //  UI widgets bind ONLY to this service — they never care which transport
// //  delivered the data.
// //
// //  DATA FLOW (inbound)
// //  ────────────────────
// //  MQTT  → MQTTService.initialize()
// //              → seatDataService.dispatch(topic, rawString)
// //
// //  BLE   → BLEService._handleIncomingBleJson / _handleRawSeatHeightPayload
// //              → seatDataService.dispatch(topic, value)
// //              ※ BLE is gated: if MQTT is connected, BLE inbound is ignored.
// //
// //  DATA FLOW (outbound / commands)
// //  ──────────────────────────────
// //  UI  → seatDataService.sendCommand(topic, value)
// //              → tries MQTT first
// //              → falls back to BLE write
// //              → queues offline if both unavailable
// //
// // ═══════════════════════════════════════════════════════════════════════════════
//
// import 'package:flutter/foundation.dart';
//
// /// Central state hub for all seat sensor data.
// ///
// /// Usage in any widget:
// /// ```dart
// /// final seat = SeatDataService.instance;
// ///
// /// ValueListenableBuilder<double>(
// ///   valueListenable: seat.seatHeightNotifier,
// ///   builder: (_, height, __) => Text('$height mm'),
// /// )
// /// ```
// class SeatDataService {
//   SeatDataService._();
//   static final SeatDataService instance = SeatDataService._();
//
//   // ── Sensor / state notifiers (shared by MQTT + BLE) ────────────────────────
//   final ValueNotifier<double> seatHeightNotifier     = ValueNotifier(0);
//   final ValueNotifier<bool>   seatOccupancyNotifier  = ValueNotifier(false);
//   final ValueNotifier<bool>   hw1EcuNotifier         = ValueNotifier(false);
//   final ValueNotifier<bool>   hw2EcuNotifier         = ValueNotifier(false);
//
//   /// Feedback from gateway/ECU — set true by command, forced false by feedback.
//   final ValueNotifier<bool> suspensionCompressorNotifier = ValueNotifier(false);
//   final ValueNotifier<bool> suspensionValveNotifier      = ValueNotifier(false);
//   final ValueNotifier<bool> lumbarCompressorNotifier     = ValueNotifier(false);
//   final ValueNotifier<bool> lumbarValve2Notifier         = ValueNotifier(false);
//   final ValueNotifier<bool> lumbarValve3Notifier         = ValueNotifier(false);
//
//   // ── Source priority ────────────────────────────────────────────────────────
//   //
//   // When MQTT is connected it is the authoritative source.
//   // BLE inbound data is ignored while MQTT is live to prevent double-updates.
//   // Set this notifier from DashboardScreen:
//   //   SeatDataService.instance.setMqttConnectionNotifier(
//   //       _mqttService.connectionStatusNotifier);
//   //
//   ValueListenable<bool>? _mqttConnectionListenable;
//
//   void setMqttConnectionNotifier(ValueListenable<bool> notifier) {
//     _mqttConnectionListenable = notifier;
//   }
//
//   bool get _mqttConnected => _mqttConnectionListenable?.value == true;
//
//   /// Public accessor — use this from BLEService or any external class.
//   bool get mqttConnected => _mqttConnected;
//
//   // ── Core dispatcher ────────────────────────────────────────────────────────
//   //
//   // Called by BOTH MQTTService and BLEService with a normalised
//   // (topic, rawValue) pair. rawValue is always a String.
//   //
//   // [fromBle] — set true when the call originates from BLE so the MQTT-gate
//   //             can suppress it when MQTT is live.
//
//   void dispatch(String topic, String rawValue, {bool fromBle = false}) {
//     // Gate: BLE updates are suppressed while MQTT is connected.
//     if (fromBle && _mqttConnected) {
//       if (kDebugMode) {
//         debugPrint('[SeatData] BLE update suppressed (MQTT is live): $topic=$rawValue');
//       }
//       return;
//     }
//
//     if (kDebugMode) {
//       debugPrint('[SeatData] dispatch ${fromBle ? "(BLE)" : "(MQTT)"} $topic → $rawValue');
//     }
//
//     switch (topic) {
//     // ── Height / occupancy / ECU (all arrive on seat/Height in MQTT,
//     //    or as individual BLE fields) ──────────────────────────────────────
//       case 'seat/Height':
//         _parseSeatHeightPayload(rawValue);
//         break;
//
//     // BLE may send these as individual topics
//       case 'seat/occupancy':
//         seatOccupancyNotifier.value = _truthy(rawValue);
//         break;
//
//       case 'seat/hw1':
//         hw1EcuNotifier.value = _truthy(rawValue);
//         break;
//
//       case 'seat/hw2':
//         hw2EcuNotifier.value = _truthy(rawValue);
//         break;
//
//     // ── Feedback topics (ECU tells app to turn off an actuator) ──────────
//       case 'seat/feedback/suspension/compressor1':
//         if (_isZero(rawValue)) _forceOff(suspensionCompressorNotifier);
//         break;
//
//       case 'seat/feedback/suspension/valve1':
//         if (_isZero(rawValue)) _forceOff(suspensionValveNotifier);
//         break;
//
//       case 'seat/feedback/lumbar/compressor2':
//         if (_isZero(rawValue)) _forceOff(lumbarCompressorNotifier);
//         break;
//
//       case 'seat/feedback/lumbar/valve2':
//         if (_isZero(rawValue)) _forceOff(lumbarValve2Notifier);
//         break;
//
//       case 'seat/feedback/lumbar/valve3':
//         if (_isZero(rawValue)) _forceOff(lumbarValve3Notifier);
//         break;
//
//       default:
//         if (kDebugMode) debugPrint('[SeatData] Unknown topic: $topic');
//     }
//   }
//
//   // ── Height payload parser (shared format: "D:123 O:1 HW1:0 HW2:1") ───────
//   void _parseSeatHeightPayload(String raw) {
//     final hm = RegExp(r'D:(\d+(\.\d+)?)').firstMatch(raw);
//     if (hm != null) {
//       seatHeightNotifier.value = double.tryParse(hm.group(1) ?? '0') ?? 0;
//     }
//
//     final om = RegExp(r'O:(\d)').firstMatch(raw);
//     if (om != null) {
//       seatOccupancyNotifier.value = om.group(1) == '1';
//     }
//
//     final h1 = RegExp(r'HW1:(\d)').firstMatch(raw);
//     if (h1 != null) {
//       hw1EcuNotifier.value = h1.group(1) == '1';
//     }
//
//     final h2 = RegExp(r'HW2:(\d)').firstMatch(raw);
//     if (h2 != null) {
//       hw2EcuNotifier.value = h2.group(1) == '1';
//     }
//   }
//
//   // ── Helpers ────────────────────────────────────────────────────────────────
//
//   /// Force-toggle a bool notifier to false even if it was already false.
//   /// This ensures ValueListenableBuilder rebuilds even for repeated false values.
//   void _forceOff(ValueNotifier<bool> n) {
//     n.value = true;   // triggers listeners
//     n.value = false;  // actual state
//   }
//
//   bool _isZero(String v) {
//     final s = v.trim().toLowerCase();
//     return s == '0' || s == 'false';
//   }
//
//   bool _truthy(String v) {
//     final s = v.trim().toLowerCase();
//     return s == '1' || s == 'true' || s == 'on' || s == 'yes';
//   }
//
//   // ── Dispose ────────────────────────────────────────────────────────────────
//   void dispose() {
//     seatHeightNotifier.dispose();
//     seatOccupancyNotifier.dispose();
//     hw1EcuNotifier.dispose();
//     hw2EcuNotifier.dispose();
//     suspensionCompressorNotifier.dispose();
//     suspensionValveNotifier.dispose();
//     lumbarCompressorNotifier.dispose();
//     lumbarValve2Notifier.dispose();
//     lumbarValve3Notifier.dispose();
//   }
// }

// lib/services/seat_data_service.dart
//
// ═══════════════════════════════════════════════════════════════════════
//  SeatDataService  —  SINGLE SOURCE OF TRUTH
// ═══════════════════════════════════════════════════════════════════════
//
//  ALL ValueNotifiers for seat state live here.
//  Both MQTTService and BLEService feed into this service.
//  UI widgets bind ONLY to this service — they never care which transport
//  delivered the data.
//
//  IMPORTANT (MQTT REALITY):
//  ────────────────────────
//  seat/Height topic is MULTIPLEXED.
//  Payloads arrive individually like:
//    "D:204"
//    "HW1:1"
//    "HW2:0"
//    "O:1"
//
//  DO NOT assume combined payloads.
//
// ═══════════════════════════════════════════════════════════════════════
// lib/services/seat_data_service.dart
//
// ═══════════════════════════════════════════════════════════════════════
//  SeatDataService  —  SINGLE SOURCE OF TRUTH
// ═══════════════════════════════════════════════════════════════════════
//
//  - Unified seat state for MQTT + BLE
//  - MQTT is authoritative when connected
//  - seat/Height topic is MULTIPLEXED
//  - ECU flags (HW1 / HW2) FORCE notify UI even on repeated values ✅
//
// ═══════════════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';

class SeatDataService {
  SeatDataService._();
  static final SeatDataService instance = SeatDataService._();

  // ── Core seat state ──────────────────────────────────────────────────
  final ValueNotifier<double> seatHeightNotifier = ValueNotifier(0);
  final ValueNotifier<bool> seatOccupancyNotifier = ValueNotifier(false);
  final ValueNotifier<bool> hw1EcuNotifier = ValueNotifier(false);
  final ValueNotifier<bool> hw2EcuNotifier = ValueNotifier(false);

  // ── Actuator feedback (ECU → app, forces OFF) ────────────────────────
  final ValueNotifier<bool> suspensionCompressorNotifier = ValueNotifier(false);
  final ValueNotifier<bool> suspensionValveNotifier = ValueNotifier(false);
  final ValueNotifier<bool> lumbarCompressorNotifier = ValueNotifier(false);
  final ValueNotifier<bool> lumbarValve2Notifier = ValueNotifier(false);
  final ValueNotifier<bool> lumbarValve3Notifier = ValueNotifier(false);
  // Mqtt Connection status with broker of gateway

  final ValueNotifier<bool> gatewayMqttConnectedNotifier = ValueNotifier(false);

// ── BLE Gateway Communication Status (BLE fallback active) ──────────
  final ValueNotifier<bool> bleGatewayStatusNotifier = ValueNotifier(false);



  // ── Source priority (MQTT > BLE) ─────────────────────────────────────
  ValueListenable<bool>? _mqttConnectionListenable;

  void setMqttConnectionNotifier(ValueListenable<bool> notifier) {
    _mqttConnectionListenable = notifier;
  }

  bool get mqttConnected => _mqttConnectionListenable?.value == true;

  // ── Central dispatcher (called by MQTT & BLE) ────────────────────────
  void dispatch(String topic, String rawValue, {bool fromBle = false}) {
    // Suppress BLE updates while MQTT is connected
    if (fromBle && mqttConnected) {
      if (kDebugMode) {
        debugPrint(
          '[SeatData] BLE update suppressed (MQTT active): $topic=$rawValue',
        );
      }
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '[SeatData] dispatch ${fromBle ? "(BLE)" : "(MQTT)"} '
            '$topic → "$rawValue"',
      );
    }

    switch (topic) {
      case 'seat/Height':
        _parseMultiplexedSeatPayload(rawValue);
        break;

      case 'seat/mqtt/status':
        _parseGatewayStatusPayload(rawValue);
        break;


      case 'seat/ble/status':
        _parseBleStatusPayload(rawValue);
        break;
    // BLE explicit topics (optional)
      case 'seat/occupancy':
        _setBool(seatOccupancyNotifier, _truthy(rawValue));
        break;

      case 'seat/hw1':
        _setBool(hw1EcuNotifier, _truthy(rawValue));
        break;

      case 'seat/hw2':
        _setBool(hw2EcuNotifier, _truthy(rawValue));
        break;

    // ECU feedback → force OFF
      case 'seat/feedback/suspension/compressor1':
        if (_isZero(rawValue)) _forceOff(suspensionCompressorNotifier);
        break;

      case 'seat/feedback/suspension/valve1':
        if (_isZero(rawValue)) _forceOff(suspensionValveNotifier);
        break;

      case 'seat/feedback/lumbar/compressor2':
        if (_isZero(rawValue)) _forceOff(lumbarCompressorNotifier);
        break;

      case 'seat/feedback/lumbar/valve2':
        if (_isZero(rawValue)) _forceOff(lumbarValve2Notifier);
        break;

      case 'seat/feedback/lumbar/valve3':
        if (_isZero(rawValue)) _forceOff(lumbarValve3Notifier);
        break;

      default:
        if (kDebugMode) {
          debugPrint('[SeatData] Unknown topic: $topic');
        }
    }
  }

  // ── FIXED: Multiplexed seat/Height parser ───────────────────────────
  //
  // Handles independent payloads:
  //   D:204
  //   HW1:1
  //   HW2:0
  //   O:1
  //
  void _parseMultiplexedSeatPayload(String raw) {
    final v = raw.trim();

    if (kDebugMode) {
      debugPrint('[SeatData] seat/Height payload: "$v"');
    }

    // Height
    final dMatch = RegExp(r'^D:(\d+(\.\d+)?)$').firstMatch(v);
    if (dMatch != null) {
      seatHeightNotifier.value =
          double.tryParse(dMatch.group(1)!) ?? seatHeightNotifier.value;
      return;
    }

    // Occupancy
    if (v.startsWith('O:')) {
      _setBool(seatOccupancyNotifier, _truthy(v.substring(2)));
      return;
    }

    // ECU flags (FORCE notify even on repeated values ✅)
    if (v.startsWith('HW1:')) {
      _setBool(hw1EcuNotifier, _truthy(v.substring(4)));
      return;
    }

    if (v.startsWith('HW2:')) {
      _setBool(hw2EcuNotifier, _truthy(v.substring(4)));
      return;
    }

    if (kDebugMode) {
      debugPrint('[SeatData] Unhandled seat payload: "$v"');
    }
  }

  void _parseGatewayStatusPayload(String raw) {
    final v = raw.trim();

    if (kDebugMode) debugPrint('[SeatData] seat/mqtt/status payload: "$v"');

    // Handles "connection:1" / "connection:0"
    final connMatch = RegExp(
      r'^MS\s*:\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(v);

    if (connMatch != null) {
      _setBool(gatewayMqttConnectedNotifier, _truthy(connMatch.group(1)!.trim()));
      return;
    }

    // Handles plain "1" / "0" / "true" / "false"
    _setBool(gatewayMqttConnectedNotifier, _truthy(v));
  }

  // Debounce fields
  DateTime? _lastBleStatusTime;
  bool? _lastBleStatus;

  void _parseBleStatusPayload(String raw) {
    final v = raw.trim();

    if (kDebugMode) debugPrint('[SeatData] seat/ble/status payload: "$v"');

    bool? newStatus;

    // Handles "BS:1" / "BS:0"
    final bsMatch = RegExp(
      r'^BS\s*:\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(v);

    if (bsMatch != null) {
      newStatus = _truthy(bsMatch.group(1)!.trim());
    } else {
      // Fallback: plain "1" / "0" / "true" / "false"
      newStatus = _truthy(v);
    }

    // ✅ Debounce: ignore duplicate within 1 second
    final now = DateTime.now();
    if (_lastBleStatus == newStatus &&
        _lastBleStatusTime != null &&
        now.difference(_lastBleStatusTime!) < const Duration(seconds: 1)) {
      if (kDebugMode) {
        debugPrint('[SeatData] BLE status debounced (duplicate): $newStatus');
      }
      return;
    }

    _lastBleStatus = newStatus;
    _lastBleStatusTime = now;

    _setBool(bleGatewayStatusNotifier, newStatus);
  }

  // ── Helpers ─────────────────────────────────────────────────────────

  /// ✅ Forces UI rebuild even if value is unchanged
  // void _setBool(ValueNotifier<bool> notifier, bool newValue) {
  //   if (notifier.value == newValue) {
  //     notifier.value = !newValue; // force notify
  //   }
  //   notifier.value = newValue;
  // }

  // ✅ AFTER - only notifies when value actually changes
  void _setBool(ValueNotifier<bool> notifier, bool newValue) {
    if (notifier.value != newValue) {
      notifier.value = newValue;
    }
  }

  /// Used for ECU feedback to force OFF
  void _forceOff(ValueNotifier<bool> notifier) {
    notifier.value = true;
    notifier.value = false;
  }

  bool _isZero(String v) {
    final s = v.trim().toLowerCase();
    return s == '0' || s == 'false';
  }

  bool _truthy(String v) {
    final s = v.trim().toLowerCase();
    return s == '1' || s == 'true' || s == 'on' || s == 'yes';
  }

  // void updateBleConnection(bool isConnected) {
  //   if (kDebugMode) {
  //     debugPrint('[SeatData] BLE → ${isConnected ? "CONNECTED" : "DISCONNECTED"}');
  //   }
  //   _setBool(bleConnectedNotifier, isConnected);
  // }

  // ── Cleanup ─────────────────────────────────────────────────────────
  void dispose() {
    seatHeightNotifier.dispose();
    seatOccupancyNotifier.dispose();
    hw1EcuNotifier.dispose();
    hw2EcuNotifier.dispose();
    suspensionCompressorNotifier.dispose();
    suspensionValveNotifier.dispose();
    lumbarCompressorNotifier.dispose();
    lumbarValve2Notifier.dispose();
    lumbarValve3Notifier.dispose();

    gatewayMqttConnectedNotifier.dispose();
    bleGatewayStatusNotifier.dispose();
  }
}