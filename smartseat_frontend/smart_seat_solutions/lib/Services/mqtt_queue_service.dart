// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// import 'offline_queue_service.dart';
//
// // Forward-declare to avoid circular imports — inject the actual MQTTService.
// typedef MqttPublishFn = Future<void> Function(String topic, String message);
//
// /// Handles syncing offline data (BLE queue + personalization) to MQTT
// /// when the connection is restored.
// ///
// /// Usage:
// /// ```dart
// /// final syncService = MqttSyncService(publishFn: _mqttService.publishMessage);
// /// syncService.attach(connectionNotifier);   // call once in initState
// /// ```
// class MqttSyncService {
//   MqttSyncService({required MqttPublishFn publishFn})
//       : _publish = publishFn;
//
//   final MqttPublishFn _publish;
//   final OfflineQueueService _queue = OfflineQueueService();
//   final FlutterSecureStorage _store = const FlutterSecureStorage();
//
//   ValueNotifier<bool>? _connectionNotifier;
//   bool _syncInProgress = false;
//
//   // ─── Attach / Detach ────────────────────────────────────────────────────────
//
//   void attach(ValueNotifier<bool> connectionNotifier) {
//     _connectionNotifier = connectionNotifier;
//     _connectionNotifier!.addListener(_onConnectionChanged);
//     debugPrint('[MqttSyncService] Attached to connection notifier');
//   }
//
//   void detach() {
//     _connectionNotifier?.removeListener(_onConnectionChanged);
//     _connectionNotifier = null;
//   }
//
//   // ─── Listener ───────────────────────────────────────────────────────────────
//
//   void _onConnectionChanged() {
//     final connected = _connectionNotifier?.value ?? false;
//     if (connected) {
//       debugPrint('[MqttSyncService] MQTT reconnected → starting sync');
//       _syncAll();
//     }
//   }
//
//   // ─── Main sync entry point ───────────────────────────────────────────────────
//
//   Future<void> _syncAll() async {
//     if (_syncInProgress) return;
//     _syncInProgress = true;
//
//     try {
//       final userId = await _getCurrentUserId();
//       if (userId == null) {
//         debugPrint('[MqttSyncService] No current user – skipping sync');
//         return;
//       }
//
//       await _syncBleQueue(userId);
//       await _syncPersonalization(userId);
//     } catch (e) {
//       debugPrint('[MqttSyncService] Sync error: $e');
//     } finally {
//       _syncInProgress = false;
//     }
//   }
//
//   // ─── BLE Queue Sync ─────────────────────────────────────────────────────────
//
//   Future<void> _syncBleQueue(String userId) async {
//     final commands = await _queue.getBleQueue(userId);
//     if (commands.isEmpty) {
//       debugPrint('[MqttSyncService] BLE queue empty – nothing to sync');
//       return;
//     }
//
//     debugPrint('[MqttSyncService] Syncing ${commands.length} BLE commands...');
//
//     final batch = {
//       'userId': userId,
//       'commands': commands,
//       'syncedAt': DateTime.now().toUtc().toIso8601String(),
//     };
//
//     try {
//       await _publish('seat/ble/offline/batch', jsonEncode(batch));
//       await _queue.clearBleQueue(userId);
//       debugPrint('[MqttSyncService] BLE batch synced ✓');
//     } catch (e) {
//       debugPrint('[MqttSyncService] BLE batch sync failed: $e');
//       // Keep queue intact — will retry on next reconnect
//     }
//   }
//
//   // ─── Personalization Sync ───────────────────────────────────────────────────
//
//   Future<void> _syncPersonalization(String userId) async {
//     final dirty = await _queue.isPersonalizationDirty(userId);
//     if (!dirty) {
//       debugPrint('[MqttSyncService] Personalization clean – nothing to sync');
//       return;
//     }
//
//     final data = await _queue.getPersonalization(userId);
//     if (data == null) {
//       debugPrint('[MqttSyncService] Personalization dirty but no data found');
//       await _queue.markPersonalizationSynced(userId);
//       return;
//     }
//
//     debugPrint('[MqttSyncService] Syncing personalization...');
//     try {
//       await _publish('seat/personalize', jsonEncode(data));
//       await _queue.markPersonalizationSynced(userId);
//       debugPrint('[MqttSyncService] Personalization synced ✓');
//     } catch (e) {
//       debugPrint('[MqttSyncService] Personalization sync failed: $e');
//     }
//   }
//
//   // ─── Manual trigger (call when MQTT first connects) ─────────────────────────
//
//   Future<void> syncNow() async {
//     debugPrint('[MqttSyncService] Manual sync triggered');
//     await _syncAll();
//   }
//
//   // ─── Helpers ────────────────────────────────────────────────────────────────
//
//   Future<String?> _getCurrentUserId() async {
//     // Prefer secure storage last_user_id (set on PIN/biometric login)
//     try {
//       final fromSecure = await _store.read(key: 'app:last_user_id');
//       if (fromSecure != null && fromSecure.isNotEmpty) return fromSecure;
//     } catch (_) {}
//
//     // Fall back to SharedPreferences (set on online login)
//     final prefs = await SharedPreferences.getInstance();
//     final id = prefs.getInt('userId');
//     return id != null ? id.toString() : null;
//   }
// }


import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_log_service.dart';

import 'offline_queue_service.dart';


typedef MqttPublishFn = Future<void> Function(String topic, String message);

/// Syncs offline data to MQTT when connection is restored.
///
/// BLE command logs  → uses [BleLogService]  → topic: seat/ble/offline/batch
/// Personalization   → uses [OfflineQueueService] → topic: seat/personalize
///
/// Attach once in initState, call syncNow() after MQTT initializes,
/// detach in dispose.
class MqttSyncService {
  MqttSyncService({required MqttPublishFn publishFn}) : _publish = publishFn;

  final MqttPublishFn _publish;
  final OfflineQueueService _queue = OfflineQueueService();
  final FlutterSecureStorage _store = const FlutterSecureStorage();

  ValueNotifier<bool>? _connectionNotifier;
  bool _syncInProgress = false;

  // ─── Attach / Detach ────────────────────────────────────────────────────────

  void attach(ValueNotifier<bool> connectionNotifier) {
    _connectionNotifier = connectionNotifier;
    _connectionNotifier!.addListener(_onConnectionChanged);
    debugPrint('[MqttSyncService] Attached to connection notifier');
  }

  void detach() {
    _connectionNotifier?.removeListener(_onConnectionChanged);
    _connectionNotifier = null;
    debugPrint('[MqttSyncService] Detached');
  }

  // ─── Connection listener ─────────────────────────────────────────────────────

  void _onConnectionChanged() {
    final connected = _connectionNotifier?.value ?? false;
    if (connected) {
      debugPrint('[MqttSyncService] MQTT reconnected → triggering sync');
      syncNow();
    }
  }

  // ─── Public trigger ──────────────────────────────────────────────────────────

  /// Call after MQTT initializes to drain any data queued during offline period.
  Future<void> syncNow() async {
    if (_syncInProgress) return;
    _syncInProgress = true;

    try {
      final userId = await _getCurrentUserId();
      debugPrint('[MqttSyncService] Starting sync (userId=$userId)');

      // 1. Sync BLE command logs via BleLogService
      await _syncBleLogsViaBleLogService();

      // 2. Sync personalization via OfflineQueueService
      if (userId != null) {
        await _syncPersonalization(userId);
      }
    } catch (e) {
      debugPrint('[MqttSyncService] Sync error: $e');
    } finally {
      _syncInProgress = false;
    }
  }

  // ─── BLE Log Sync ────────────────────────────────────────────────────────────
  //
  // Delegates entirely to BleLogService which owns the log storage.
  // BleLogService builds the exact batch format:
  // {
  //   "logs": [
  //     { "id": "...", "timestamp": "...", "commandSent": {...}, "deviceId": "..." },
  //     ...
  //   ],
  //   "count": N,
  //   "syncedAt": "..."
  // }
  // and publishes to seat/ble/offline/batch, then clears storage on success.

  Future<void> _syncBleLogsViaBleLogService() async {
    final logCount = await BleLogService.instance.logCount();

    if (logCount == 0) {
      debugPrint('[MqttSyncService] BLE log empty — nothing to sync');
      return;
    }

    debugPrint('[MqttSyncService] Syncing $logCount BLE log entries '
        '→ seat/ble/offline/batch');

    // BleLogService.onMqttReconnected handles build + publish + clear
    await BleLogService.instance.onMqttReconnected(
      publishCallback: (topic, payload) async {
        try {
          await _publish(topic, payload);
          debugPrint('[MqttSyncService] BLE batch published ✓ ($logCount entries)');
          return true;
        } catch (e) {
          debugPrint('[MqttSyncService] BLE batch publish FAILED (will retry): $e');
          return false;
        }
      },
    );
  }

  // ─── Personalization Sync ────────────────────────────────────────────────────

  Future<void> _syncPersonalization(String userId) async {
    final dirty = await _queue.isPersonalizationDirty(userId);

    if (!dirty) {
      debugPrint('[MqttSyncService] Personalization clean — nothing to sync');
      return;
    }

    final data = await _queue.getPersonalization(userId);
    if (data == null) {
      debugPrint('[MqttSyncService] Dirty flag set but no data — clearing flag');
      await _queue.markPersonalizationSynced(userId);
      return;
    }

    debugPrint('[MqttSyncService] Syncing personalization → seat/personalize');

    try {
      await _publish('seat/personalize', jsonEncode(data));
      await _queue.markPersonalizationSynced(userId);
      debugPrint('[MqttSyncService] Personalization synced ✓');
    } catch (e) {
      // Keep dirty flag — will retry on next reconnect
      debugPrint('[MqttSyncService] Personalization publish FAILED (will retry): $e');
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  Future<String?> _getCurrentUserId() async {
    try {
      final fromSecure = await _store.read(key: 'app:last_user_id');
      if (fromSecure != null && fromSecure.isNotEmpty) return fromSecure;
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('userId');
    return id != null ? id.toString() : null;
  }
}