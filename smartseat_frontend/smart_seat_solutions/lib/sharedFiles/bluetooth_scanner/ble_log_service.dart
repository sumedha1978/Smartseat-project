// import 'dart:async';
// import 'dart:convert';
// import 'package:flutter/foundation.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
//
// /// BleLogService
// ///
// /// Responsibilities:
// ///   1. Log every BLE command sent to Flutter Secure Storage.
// ///   2. When MQTT reconnects, batch-publish all queued BLE logs to
// ///      `seat/ble/offline/batch` in the exact format the server expects:
// ///      {
// ///        "logs": [
// ///          {
// ///            "id": "1774254601949_10",
// ///            "timestamp": "2026-03-23T14:00:01.949Z",
// ///            "commandSent": { ...full command object },   ← OBJECT not string
// ///            "deviceId": "3C:8A:1F:09:7F:BA"
// ///          },
// ///          ...
// ///        ],
// ///        "count": N,
// ///        "syncedAt": "..."
// ///      }
// ///   3. Store offline personalization payloads and sync them to
// ///      `seat/personalize` when MQTT reconnects.
// ///
// /// All storage is encrypted via flutter_secure_storage.
// /// Logs are capped at [_maxLogEntries] to prevent unbounded growth.
// ///
// /// ── Quick usage ──────────────────────────────────────────────────────────────
// ///
// ///   // Log a command (commandPayload is a Map, NOT a JSON string)
// ///   final id = await BleLogService.instance.logCommand(
// ///     commandPayload: {"userId": 6, "topic": "seat/heater1", "value": 1,
// ///                      "timestamp": "..."},
// ///     deviceId: 'AA:BB:CC:DD:EE:FF',
// ///   );
// ///
// ///   // Save offline personalization
// ///   await BleLogService.instance.saveOfflinePersonalization(jsonPayload);
// ///
// ///   // Call when MQTT reconnects — syncs logs + personalization
// ///   await BleLogService.instance.onMqttReconnected(publishCallback: fn);
// ///
// class BleLogService {
//   // ─── Singleton ───────────────────────────────────────────────────────────────
//   static final BleLogService _instance = BleLogService._internal();
//   static BleLogService get instance => _instance;
//   BleLogService._internal();
//
//   // ─── Secure storage keys ─────────────────────────────────────────────────────
//   static const String _logKey = 'ble_offline_logs';
//   static const String _personalizationKey = 'ble_offline_personalization';
//
//   // ─── Limits ──────────────────────────────────────────────────────────────────
//   static const int _maxLogEntries = 500;
//
//   // ─── Response attachment window ──────────────────────────────────────────────
//   static const Duration _responseWindow = Duration(seconds: 5);
//
//   // ─── Secure storage instance ─────────────────────────────────────────────────
//   // IMPORTANT: encryptedSharedPreferences: false → Android Keystore backend.
//   // This ensures SharedPreferences.clear() on logout does NOT wipe BLE logs.
//   final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
//     aOptions: AndroidOptions(
//       encryptedSharedPreferences: false, // ← Keystore, survives prefs.clear()
//     ),
//     iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
//   );
//
//   // ─── Pending response trackers ───────────────────────────────────────────────
//   final Map<String, _PendingEntry> _pendingResponses = {};
//
//   // ─── ID counter ──────────────────────────────────────────────────────────────
//   int _idCounter = 0;
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PUBLIC API — LOGGING
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   /// Log a BLE command that was sent to the device.
//   ///
//   /// [commandPayload] must be a Map (will be stored as a JSON object in the
//   /// batch — NOT as a string). This matches the server's expected format.
//   ///
//   /// Returns the log entry [id].
//   Future<String> logCommand({
//     required Map<String, dynamic> commandPayload,
//     String? deviceId,
//   }) async {
//     final entry = _BleLogEntry(
//       id: _generateId(),
//       timestamp: DateTime.now().toUtc().toIso8601String(),
//       commandSent: commandPayload,   // stored as Map, serialised as object
//       responseReceived: null,
//       deviceId: deviceId,
//     );
//
//     await _appendEntry(entry);
//     _schedulePendingResponse(entry.id);
//
//     debugPrint('[BleLogService] Command logged — id: ${entry.id} '
//         'topic: ${commandPayload['topic'] ?? 'personalize'}');
//     return entry.id;
//   }
//
//   /// Log a standalone BLE response (not linked to a command).
//   Future<void> logResponse({
//     required String response,
//     String? deviceId,
//   }) async {
//     final entry = _BleLogEntry(
//       id: _generateId(),
//       timestamp: DateTime.now().toUtc().toIso8601String(),
//       commandSent: null,
//       responseReceived: response,
//       deviceId: deviceId,
//     );
//
//     await _appendEntry(entry);
//     debugPrint('[BleLogService] Response logged — id: ${entry.id}');
//   }
//
//   /// Attach a BLE response to a previously logged command entry.
//   /// Only works within [_responseWindow] of the original [logCommand] call.
//   Future<void> attachResponse({
//     required String logEntryId,
//     required String response,
//   }) async {
//     final pending = _pendingResponses[logEntryId];
//
//     if (pending != null && !pending.isExpired) {
//       pending.cancel();
//       _pendingResponses.remove(logEntryId);
//     } else {
//       debugPrint('[BleLogService] attachResponse: window expired for $logEntryId');
//       return;
//     }
//
//     final allEntries = await _loadEntries();
//     final index = allEntries.indexWhere((e) => e.id == logEntryId);
//     if (index != -1) {
//       allEntries[index] = allEntries[index].copyWith(responseReceived: response);
//       await _saveEntries(allEntries);
//       debugPrint('[BleLogService] Response attached to entry $logEntryId');
//     }
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PUBLIC API — MQTT SYNC
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   /// Call every time MQTT successfully reconnects.
//   ///
//   /// Publishes:
//   ///   1. All queued BLE logs → `seat/ble/offline/batch`
//   ///   2. Pending offline personalization → `seat/personalize`
//   ///
//   /// [publishCallback] receives (topic, jsonPayload) and returns `true` on success.
//   Future<bool> onMqttReconnected({
//     required Future<bool> Function(String topic, String payload) publishCallback,
//   }) async {
//     bool anySynced = false;
//     anySynced |= await _syncBleLogs(publishCallback: publishCallback);
//     anySynced |= await syncPersonalizationIfPending(publishCallback: publishCallback);
//     return anySynced;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PUBLIC API — OFFLINE PERSONALIZATION
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   /// Persist [jsonPayload] (JSON string) so it can be synced to
//   /// `seat/personalize` when MQTT reconnects.
//   Future<void> saveOfflinePersonalization(String jsonPayload) async {
//     try {
//       await _secureStorage.write(key: _personalizationKey, value: jsonPayload);
//       debugPrint('[BleLogService] Offline personalization saved.');
//     } catch (e) {
//       debugPrint('[BleLogService] Failed to save offline personalization: $e');
//     }
//   }
//
//   /// If an offline personalization payload exists, publish it and clear it.
//   Future<bool> syncPersonalizationIfPending({
//     required Future<bool> Function(String topic, String payload) publishCallback,
//   }) async {
//     try {
//       final stored = await _secureStorage.read(key: _personalizationKey);
//       if (stored == null || stored.isEmpty) return false;
//
//       debugPrint('[BleLogService] Syncing offline personalization...');
//       final success = await publishCallback('seat/personalize', stored);
//
//       if (success) {
//         await _secureStorage.delete(key: _personalizationKey);
//         debugPrint('[BleLogService] Offline personalization synced and cleared ✓');
//       } else {
//         debugPrint('[BleLogService] Personalization publish failed — retaining for retry');
//       }
//       return success;
//     } catch (e) {
//       debugPrint('[BleLogService] Error syncing personalization: $e');
//       return false;
//     }
//   }
//
//   Future<bool> hasOfflinePersonalization() async {
//     try {
//       final stored = await _secureStorage.read(key: _personalizationKey);
//       return stored != null && stored.isNotEmpty;
//     } catch (_) {
//       return false;
//     }
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PUBLIC API — INSPECTION / MAINTENANCE
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   /// Returns all stored log entries as plain maps (for debugging / display).
//   Future<List<Map<String, dynamic>>> getAllLogs() async {
//     final entries = await _loadEntries();
//     return entries.map((e) => e.toJson()).toList();
//   }
//
//   Future<int> logCount() async {
//     final entries = await _loadEntries();
//     return entries.length;
//   }
//
//   Future<void> clearLogs() async {
//     try {
//       await _secureStorage.delete(key: _logKey);
//       debugPrint('[BleLogService] All BLE logs cleared.');
//     } catch (e) {
//       debugPrint('[BleLogService] Error clearing logs: $e');
//     }
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PRIVATE — BLE LOG SYNC
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<bool> _syncBleLogs({
//     required Future<bool> Function(String topic, String payload) publishCallback,
//   }) async {
//     try {
//       final entries = await _loadEntries();
//       if (entries.isEmpty) {
//         debugPrint('[BleLogService] No BLE logs to sync.');
//         return false;
//       }
//
//       debugPrint('[BleLogService] Syncing ${entries.length} BLE log(s) '
//           '→ seat/ble/offline/batch');
//
//       // Build the exact batch payload the server expects
//       final payload = jsonEncode({
//         'logs': entries.map((e) => e.toJson()).toList(),
//         'count': entries.length,
//         'syncedAt': DateTime.now().toUtc().toIso8601String(),
//       });
//
//       final success = await publishCallback('seat/ble/offline/batch', payload);
//
//       if (success) {
//         await clearLogs();
//         debugPrint('[BleLogService] BLE logs synced and cleared ✓ '
//             '(${entries.length} entries)');
//       } else {
//         debugPrint('[BleLogService] BLE log publish failed — retaining for retry');
//       }
//       return success;
//     } catch (e) {
//       debugPrint('[BleLogService] Error syncing BLE logs: $e');
//       return false;
//     }
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   //  PRIVATE — STORAGE HELPERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<List<_BleLogEntry>> _loadEntries() async {
//     try {
//       final raw = await _secureStorage.read(key: _logKey);
//       if (raw == null || raw.isEmpty) return [];
//       final List<dynamic> decoded = jsonDecode(raw);
//       return decoded
//           .map((json) => _BleLogEntry.fromJson(json as Map<String, dynamic>))
//           .toList();
//     } catch (e) {
//       debugPrint('[BleLogService] Error loading entries: $e');
//       return [];
//     }
//   }
//
//   Future<void> _saveEntries(List<_BleLogEntry> entries) async {
//     try {
//       final jsonStr = jsonEncode(entries.map((e) => e.toJson()).toList());
//       await _secureStorage.write(key: _logKey, value: jsonStr);
//     } catch (e) {
//       debugPrint('[BleLogService] Error saving entries: $e');
//     }
//   }
//
//   Future<void> _appendEntry(_BleLogEntry entry) async {
//     final entries = await _loadEntries();
//     entries.add(entry);
//
//     if (entries.length > _maxLogEntries) {
//       final overflow = entries.length - _maxLogEntries;
//       entries.removeRange(0, overflow);
//       debugPrint('[BleLogService] Overflow: removed $overflow oldest entries.');
//     }
//
//     await _saveEntries(entries);
//   }
//
//   void _schedulePendingResponse(String entryId) {
//     final timer = Timer(_responseWindow, () {
//       _pendingResponses.remove(entryId);
//     });
//     _pendingResponses[entryId] = _PendingEntry(timer: timer);
//   }
//
//   String _generateId() {
//     _idCounter++;
//     return '${DateTime.now().millisecondsSinceEpoch}_$_idCounter';
//   }
// }
//
// // ═══════════════════════════════════════════════════════════════════════════════
// //  DATA MODEL
// // ═══════════════════════════════════════════════════════════════════════════════
//
// class _BleLogEntry {
//   final String id;
//   final String timestamp;
//
//   /// The command payload stored as a Map (serialised as a JSON object in the
//   /// batch — NOT as a string).
//   final Map<String, dynamic>? commandSent;
//
//   final String? responseReceived;
//   final String? deviceId;
//
//   const _BleLogEntry({
//     required this.id,
//     required this.timestamp,
//     this.commandSent,
//     this.responseReceived,
//     this.deviceId,
//   });
//
//   _BleLogEntry copyWith({String? responseReceived}) {
//     return _BleLogEntry(
//       id: id,
//       timestamp: timestamp,
//       commandSent: commandSent,
//       responseReceived: responseReceived ?? this.responseReceived,
//       deviceId: deviceId,
//     );
//   }
//
//   Map<String, dynamic> toJson() => {
//     'id': id,
//     'timestamp': timestamp,
//     // commandSent is a Map → serialised as a nested JSON object (not a string)
//     if (commandSent != null) 'commandSent': commandSent,
//     if (responseReceived != null) 'responseReceived': responseReceived,
//     if (deviceId != null) 'deviceId': deviceId,
//   };
//
//   factory _BleLogEntry.fromJson(Map<String, dynamic> json) {
//     // Handle both old format (commandSent as string) and new (commandSent as object)
//     Map<String, dynamic>? cmdSent;
//     final raw = json['commandSent'];
//     if (raw is Map<String, dynamic>) {
//       cmdSent = raw;
//     } else if (raw is String && raw.isNotEmpty) {
//       // Migrate old string-encoded entries
//       try {
//         cmdSent = jsonDecode(raw) as Map<String, dynamic>;
//       } catch (_) {
//         cmdSent = {'raw': raw};
//       }
//     }
//
//     return _BleLogEntry(
//       id: json['id'] as String? ?? '',
//       timestamp: json['timestamp'] as String? ?? '',
//       commandSent: cmdSent,
//       responseReceived: json['responseReceived'] as String?,
//       deviceId: json['deviceId'] as String?,
//     );
//   }
// }
//
// // ─── Pending response tracker ────────────────────────────────────────────────
//
// class _PendingEntry {
//   final Timer timer;
//   bool _cancelled = false;
//
//   _PendingEntry({required this.timer});
//
//   bool get isExpired => !timer.isActive || _cancelled;
//
//   void cancel() {
//     _cancelled = true;
//     timer.cancel();
//   }
// }

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// BleLogService
///
/// Responsibilities:
///   1. Log every BLE command sent to Flutter Secure Storage.
///   2. When MQTT reconnects, batch-publish all queued BLE logs to
///      `seat/ble/offline/batch` in the exact format the server expects:
///      {
///        "logs": [
///          {
///            "id": "1774254601949_10",
///            "timestamp": "2026-03-23T14:00:01.949Z",
///            "commandSent": { ...full command object },   ← OBJECT not string
///            "deviceId": "3C:8A:1F:09:7F:BA"
///          },
///          ...
///        ],
///        "count": N,
///        "syncedAt": "..."
///      }
///   3. Store offline personalization payloads and sync them to
///      `seat/personalize` when MQTT reconnects.
///
/// All storage is encrypted via flutter_secure_storage.
/// Logs are capped at [_maxLogEntries] to prevent unbounded growth.
///
class BleLogService {
  // ─── Singleton ───────────────────────────────────────────────────────────────
  static final BleLogService _instance = BleLogService._internal();
  static BleLogService get instance => _instance;
  BleLogService._internal();

  // ─── Secure storage keys ─────────────────────────────────────────────────────
  static const String _logKey = 'ble_offline_logs';
  static const String _personalizationKey = 'ble_offline_personalization';

  // ─── Limits ──────────────────────────────────────────────────────────────────
  static const int _maxLogEntries = 500;

  // ─── Response attachment window ──────────────────────────────────────────────
  static const Duration _responseWindow = Duration(seconds: 5);

  // ─── Secure storage instance ─────────────────────────────────────────────────
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: false,
    ),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // ─── Pending response trackers ───────────────────────────────────────────────
  final Map<String, _PendingEntry> _pendingResponses = {};

  // ─── ID counter ──────────────────────────────────────────────────────────────
  int _idCounter = 0;

  // ═══════════════════════════════════════════════════════════════════════════
  //  PUBLIC API — LOGGING
  // ═══════════════════════════════════════════════════════════════════════════

  /// Log a BLE command that was sent to the device.
  ///
  /// [commandPayload] can be either:
  ///   - Individual command: {"userId": 6, "topic": "seat/fan", "value": 1, "timestamp": "..."}
  ///   - Full personalization: {"userId": 6, "suspension": {...}, "lumbar": {...}, "climate": {...}, "timestamp": "..."}
  ///
  /// Full personalization payloads will be automatically split into individual
  /// commands and each will be logged separately.
  ///
  /// Returns the log entry [id] or list of IDs if multiple commands.
  Future<dynamic> logCommand({
    required Map<String, dynamic> commandPayload,
    String? deviceId,
    bool isPersonalization = false,
  }) async {
    // Check if this is a full personalization payload (has nested objects)
    if (_isFullPersonalizationPayload(commandPayload)) {
      // Split into individual commands and log each one
      final commands = _splitPersonalizationIntoCommands(commandPayload, isPersonalization);
      final ids = <String>[];

      for (final cmd in commands) {
        final id = await _logSingleCommand(cmd, deviceId);
        ids.add(id);
      }

      debugPrint('[BleLogService] Personalization split into ${commands.length} commands');
      return ids;
    } else {
      // Single command
      return await _logSingleCommand(commandPayload, deviceId);
    }
  }

  Future<String> _logSingleCommand(
      Map<String, dynamic> commandPayload,
      String? deviceId,
      ) async {
    final entry = _BleLogEntry(
      id: _generateId(),
      timestamp: DateTime.now().toUtc().toIso8601String(),
      commandSent: commandPayload,
      responseReceived: null,
      deviceId: deviceId,
    );

    await _appendEntry(entry);
    _schedulePendingResponse(entry.id);

    debugPrint('[BleLogService] Command logged — id: ${entry.id} '
        'topic: ${commandPayload['topic'] ?? 'unknown'}');
    return entry.id;
  }

  /// Log a standalone BLE response (not linked to a command).
  Future<void> logResponse({
    required String response,
    String? deviceId,
  }) async {
    final entry = _BleLogEntry(
      id: _generateId(),
      timestamp: DateTime.now().toUtc().toIso8601String(),
      commandSent: null,
      responseReceived: response,
      deviceId: deviceId,
    );

    await _appendEntry(entry);
    debugPrint('[BleLogService] Response logged — id: ${entry.id}');
  }

  /// Attach a BLE response to a previously logged command entry.
  Future<void> attachResponse({
    required String logEntryId,
    required String response,
  }) async {
    final pending = _pendingResponses[logEntryId];

    if (pending != null && !pending.isExpired) {
      pending.cancel();
      _pendingResponses.remove(logEntryId);
    } else {
      debugPrint('[BleLogService] attachResponse: window expired for $logEntryId');
      return;
    }

    final allEntries = await _loadEntries();
    final index = allEntries.indexWhere((e) => e.id == logEntryId);
    if (index != -1) {
      allEntries[index] = allEntries[index].copyWith(responseReceived: response);
      await _saveEntries(allEntries);
      debugPrint('[BleLogService] Response attached to entry $logEntryId');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PUBLIC API — MQTT SYNC
  // ═══════════════════════════════════════════════════════════════════════════

  /// Call every time MQTT successfully reconnects.
  Future<bool> onMqttReconnected({
    required Future<bool> Function(String topic, String payload) publishCallback,
  }) async {
    bool anySynced = false;
    anySynced |= await _syncBleLogs(publishCallback: publishCallback);
    anySynced |= await syncPersonalizationIfPending(publishCallback: publishCallback);
    return anySynced;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PUBLIC API — OFFLINE PERSONALIZATION
  // ═══════════════════════════════════════════════════════════════════════════

  /// Save offline personalization payload (full state) to be synced separately.
  Future<void> saveOfflinePersonalization(Map<String, dynamic> personalizationPayload) async {
    try {
      // Add savedAt timestamp
      final payloadWithTimestamp = {
        ...personalizationPayload,
        'savedAt': DateTime.now().toUtc().toIso8601String(),
      };

      final jsonString = jsonEncode(payloadWithTimestamp);
      await _secureStorage.write(key: _personalizationKey, value: jsonString);
      debugPrint('[BleLogService] Offline personalization saved.');
    } catch (e) {
      debugPrint('[BleLogService] Failed to save offline personalization: $e');
    }
  }

  /// Sync pending personalization payload to seat/personalize topic.
  Future<bool> syncPersonalizationIfPending({
    required Future<bool> Function(String topic, String payload) publishCallback,
  }) async {
    try {
      final stored = await _secureStorage.read(key: _personalizationKey);
      if (stored == null || stored.isEmpty) return false;

      debugPrint('[BleLogService] Syncing offline personalization...');
      final success = await publishCallback('seat/personalize', stored);

      if (success) {
        await _secureStorage.delete(key: _personalizationKey);
        debugPrint('[BleLogService] Offline personalization synced and cleared ✓');
      } else {
        debugPrint('[BleLogService] Personalization publish failed — retaining for retry');
      }
      return success;
    } catch (e) {
      debugPrint('[BleLogService] Error syncing personalization: $e');
      return false;
    }
  }

  Future<bool> hasOfflinePersonalization() async {
    try {
      final stored = await _secureStorage.read(key: _personalizationKey);
      return stored != null && stored.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PUBLIC API — INSPECTION / MAINTENANCE
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getAllLogs() async {
    final entries = await _loadEntries();
    return entries.map((e) => e.toJson()).toList();
  }

  Future<int> logCount() async {
    final entries = await _loadEntries();
    return entries.length;
  }

  Future<void> clearLogs() async {
    try {
      await _secureStorage.delete(key: _logKey);
      debugPrint('[BleLogService] All BLE logs cleared.');
    } catch (e) {
      debugPrint('[BleLogService] Error clearing logs: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PRIVATE — PAYLOAD PROCESSING
  // ═══════════════════════════════════════════════════════════════════════════

  bool _isFullPersonalizationPayload(Map<String, dynamic> payload) {
    // Check if payload contains nested objects (suspension, lumbar, climate)
    return payload.containsKey('suspension') ||
        payload.containsKey('lumbar') ||
        payload.containsKey('climate');
  }

  /// Split a full personalization payload into individual command objects.
  List<Map<String, dynamic>> _splitPersonalizationIntoCommands(
      Map<String, dynamic> personalizationPayload,
      bool isPersonalization,
      ) {
    final commands = <Map<String, dynamic>>[];
    final commonFields = <String, dynamic>{};

    // Extract common fields
    if (personalizationPayload.containsKey('userId')) {
      commonFields['userId'] = personalizationPayload['userId'];
    }
    if (personalizationPayload.containsKey('timestamp')) {
      commonFields['timestamp'] = personalizationPayload['timestamp'];
    }

    // Process suspension commands
    if (personalizationPayload.containsKey('suspension')) {
      final suspension = personalizationPayload['suspension'] as Map<String, dynamic>;

      if (suspension.containsKey('compressorActive')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/suspension/compressor1',
          'value': suspension['compressorActive'],
        });
      }

      if (suspension.containsKey('compressorLevel')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/suspension/compressorLevel',
          'value': suspension['compressorLevel'],
        });
      }

      if (suspension.containsKey('valveActive')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/suspension/valve',
          'value': suspension['valveActive'],
        });
      }
    }

    // Process lumbar commands
    if (personalizationPayload.containsKey('lumbar')) {
      final lumbar = personalizationPayload['lumbar'] as Map<String, dynamic>;

      if (lumbar.containsKey('compressorActive')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/lumbar/compressor',
          'value': lumbar['compressorActive'],
        });
      }

      if (lumbar.containsKey('compressorLevel')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/lumbar/compressorLevel',
          'value': lumbar['compressorLevel'],
        });
      }

      if (lumbar.containsKey('valve1Active')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/lumbar/valve1',
          'value': lumbar['valve1Active'],
        });
      }

      if (lumbar.containsKey('valve2Active')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/lumbar/valve2',
          'value': lumbar['valve2Active'],
        });
      }
    }

    // Process climate commands
    if (personalizationPayload.containsKey('climate')) {
      final climate = personalizationPayload['climate'] as Map<String, dynamic>;

      if (climate.containsKey('fanOn')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/fan',
          'value': climate['fanOn'],
        });
      }

      if (climate.containsKey('heater1Active')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/heater1',
          'value': climate['heater1Active'],
        });
      }

      if (climate.containsKey('heater2Active')) {
        commands.add({
          ...commonFields,
          'topic': 'seat/heater2',
          'value': climate['heater2Active'],
        });
      }
    }

    return commands;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PRIVATE — BLE LOG SYNC
  // ═══════════════════════════════════════════════════════════════════════════

  Future<bool> _syncBleLogs({
    required Future<bool> Function(String topic, String payload) publishCallback,
  }) async {
    try {
      final entries = await _loadEntries();
      if (entries.isEmpty) {
        debugPrint('[BleLogService] No BLE logs to sync.');
        return false;
      }

      debugPrint('[BleLogService] Syncing ${entries.length} BLE log(s)');

      final payload = jsonEncode({
        'logs': entries.map((e) => e.toJson()).toList(),
        'count': entries.length,
        'syncedAt': DateTime.now().toUtc().toIso8601String(),
      });

      final success = await publishCallback('seat/ble/offline/batch', payload);

      if (success) {
        await clearLogs();
        debugPrint('[BleLogService] BLE logs synced and cleared ✓');
      } else {
        debugPrint('[BleLogService] BLE log publish failed — retaining for retry');
      }
      return success;
    } catch (e) {
      debugPrint('[BleLogService] Error syncing BLE logs: $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PRIVATE — STORAGE HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<_BleLogEntry>> _loadEntries() async {
    try {
      final raw = await _secureStorage.read(key: _logKey);
      if (raw == null || raw.isEmpty) return [];
      final List<dynamic> decoded = jsonDecode(raw);
      return decoded
          .map((json) => _BleLogEntry.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[BleLogService] Error loading entries: $e');
      return [];
    }
  }

  Future<void> _saveEntries(List<_BleLogEntry> entries) async {
    try {
      final jsonStr = jsonEncode(entries.map((e) => e.toJson()).toList());
      await _secureStorage.write(key: _logKey, value: jsonStr);
    } catch (e) {
      debugPrint('[BleLogService] Error saving entries: $e');
    }
  }

  Future<void> _appendEntry(_BleLogEntry entry) async {
    final entries = await _loadEntries();
    entries.add(entry);

    if (entries.length > _maxLogEntries) {
      final overflow = entries.length - _maxLogEntries;
      entries.removeRange(0, overflow);
      debugPrint('[BleLogService] Overflow: removed $overflow oldest entries.');
    }

    await _saveEntries(entries);
  }

  void _schedulePendingResponse(String entryId) {
    final timer = Timer(_responseWindow, () {
      _pendingResponses.remove(entryId);
    });
    _pendingResponses[entryId] = _PendingEntry(timer: timer);
  }

  String _generateId() {
    _idCounter++;
    return '${DateTime.now().millisecondsSinceEpoch}_$_idCounter';
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  DATA MODEL
// ═══════════════════════════════════════════════════════════════════════════════

class _BleLogEntry {
  final String id;
  final String timestamp;
  final Map<String, dynamic>? commandSent;
  final String? responseReceived;
  final String? deviceId;

  const _BleLogEntry({
    required this.id,
    required this.timestamp,
    this.commandSent,
    this.responseReceived,
    this.deviceId,
  });

  _BleLogEntry copyWith({String? responseReceived}) {
    return _BleLogEntry(
      id: id,
      timestamp: timestamp,
      commandSent: commandSent,
      responseReceived: responseReceived ?? this.responseReceived,
      deviceId: deviceId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'timestamp': timestamp,
    if (commandSent != null) 'commandSent': commandSent,
    if (responseReceived != null) 'responseReceived': responseReceived,
    if (deviceId != null) 'deviceId': deviceId,
  };

  factory _BleLogEntry.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? cmdSent;
    final raw = json['commandSent'];
    if (raw is Map<String, dynamic>) {
      cmdSent = raw;
    } else if (raw is String && raw.isNotEmpty) {
      try {
        cmdSent = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        cmdSent = {'raw': raw};
      }
    }

    return _BleLogEntry(
      id: json['id'] as String? ?? '',
      timestamp: json['timestamp'] as String? ?? '',
      commandSent: cmdSent,
      responseReceived: json['responseReceived'] as String?,
      deviceId: json['deviceId'] as String?,
    );
  }
}

// ─── Pending response tracker ────────────────────────────────────────────────

class _PendingEntry {
  final Timer timer;
  bool _cancelled = false;

  _PendingEntry({required this.timer});

  bool get isExpired => !timer.isActive || _cancelled;

  void cancel() {
    _cancelled = true;
    timer.cancel();
  }
}