import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages offline BLE command queue and personalization data per user.
/// All data is scoped by userId and persists across logout/app restarts.
class OfflineQueueService {
  static final OfflineQueueService _instance = OfflineQueueService._internal();
  factory OfflineQueueService() => _instance;
  OfflineQueueService._internal();

  final FlutterSecureStorage _store = const FlutterSecureStorage();

  // ─── Key helpers ────────────────────────────────────────────────────────────

  String _bleQueueKey(String userId) => 'u:$userId:ble_queue';
  String _personalizationKey(String userId) => 'u:$userId:personalization';
  String _personalizationSyncKey(String userId) => 'u:$userId:personalization_dirty';

  // ═══════════════════════════════════════════════════════════════════════════
  //  BLE COMMAND QUEUE
  // ═══════════════════════════════════════════════════════════════════════════

  /// Append a BLE command to the offline queue for [userId].
  ///
  /// Format stored:
  /// ```json
  /// {
  ///   "userId": "123",
  ///   "topic": "seat/suspension/compressor1",
  ///   "value": 1,
  ///   "timestamp": "2025-01-01T12:00:00.000Z"
  /// }
  /// ```
  Future<void> enqueueBleCommand({
    required String userId,
    required String topic,
    required dynamic value,
  }) async {
    final existing = await _readBleQueue(userId);
    existing.add({
      'userId': userId,
      'topic': topic,
      'value': value,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
    await _store.write(
      key: _bleQueueKey(userId),
      value: jsonEncode(existing),
    );
    debugPrint('[OfflineQueue] BLE command queued → topic=$topic value=$value '
        '(total: ${existing.length})');
  }

  /// Returns all queued BLE commands for [userId].
  Future<List<Map<String, dynamic>>> getBleQueue(String userId) async {
    return _readBleQueue(userId);
  }

  /// Clears ALL BLE commands for [userId] (call after successful MQTT sync).
  Future<void> clearBleQueue(String userId) async {
    await _store.write(key: _bleQueueKey(userId), value: jsonEncode([]));
    debugPrint('[OfflineQueue] BLE queue cleared for user=$userId');
  }

  Future<List<Map<String, dynamic>>> _readBleQueue(String userId) async {
    try {
      final raw = await _store.read(key: _bleQueueKey(userId));
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('[OfflineQueue] Error reading BLE queue: $e');
    }
    return [];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PERSONALIZATION DATA
  // ═══════════════════════════════════════════════════════════════════════════

  /// Save personalization data for [userId].
  /// Also marks it as "dirty" so it gets synced when MQTT reconnects.
  Future<void> savePersonalization({
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    final payload = {
      ...data,
      'userId': userId,
      'savedAt': DateTime.now().toUtc().toIso8601String(),
    };
    await _store.write(
      key: _personalizationKey(userId),
      value: jsonEncode(payload),
    );
    // Mark as pending sync
    await _store.write(key: _personalizationSyncKey(userId), value: 'true');
    debugPrint('[OfflineQueue] Personalization saved for user=$userId');
  }

  /// Read personalization data for [userId]. Returns null if not found.
  Future<Map<String, dynamic>?> getPersonalization(String userId) async {
    try {
      final raw = await _store.read(key: _personalizationKey(userId));
      if (raw == null || raw.isEmpty) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[OfflineQueue] Error reading personalization: $e');
      return null;
    }
  }

  /// Returns true if personalization needs to be synced to MQTT.
  Future<bool> isPersonalizationDirty(String userId) async {
    final flag = await _store.read(key: _personalizationSyncKey(userId));
    return flag == 'true';
  }

  /// Clear the dirty flag after successful MQTT sync.
  Future<void> markPersonalizationSynced(String userId) async {
    await _store.delete(key: _personalizationSyncKey(userId));
    debugPrint('[OfflineQueue] Personalization marked as synced for user=$userId');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  DEBUG HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Print a full debug dump for [userId].
  Future<void> debugDump(String userId) async {
    final queue = await getBleQueue(userId);
    final personalization = await getPersonalization(userId);
    final dirty = await isPersonalizationDirty(userId);

    debugPrint('══════════════════════════════════════════════');
    debugPrint('[DEBUG] OfflineQueueService dump for user=$userId');
    debugPrint('  BLE queue length : ${queue.length}');
    for (final cmd in queue) {
      debugPrint('    → ${cmd['topic']} = ${cmd['value']} @ ${cmd['timestamp']}');
    }
    debugPrint('  Personalization  : ${personalization != null ? 'present' : 'none'}');
    if (personalization != null) {
      debugPrint('    → $personalization');
    }
    debugPrint('  Personalization dirty (needs sync) : $dirty');
    debugPrint('══════════════════════════════════════════════');
  }
}