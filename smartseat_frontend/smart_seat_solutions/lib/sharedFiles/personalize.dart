// FILE 1: personalization_state.dart
// Create this as a new file in your project

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PersonalizationState {
  final bool compressorActive;
  final double suspensionLevel;
  final bool valveActive;
  final bool lumbarCompressorActive;
  final bool valve1Active;
  final bool valve2Active;
  final bool heater1Active;
  final bool heater2Active;
  final bool fanOn;

  PersonalizationState({
    required this.compressorActive,
    required this.suspensionLevel,
    required this.valveActive,
    required this.lumbarCompressorActive,
    required this.valve1Active,
    required this.valve2Active,
    required this.heater1Active,
    required this.heater2Active,
    required this.fanOn,
  });

  Map<String, dynamic> toJson() {
    return {
      'compressorActive': compressorActive,
      'suspensionLevel': suspensionLevel,
      'valveActive': valveActive,
      'lumbarCompressorActive': lumbarCompressorActive,
      'valve1Active': valve1Active,
      'valve2Active': valve2Active,
      'heater1Active': heater1Active,
      'heater2Active': heater2Active,
      'fanOn': fanOn,
    };
  }

  factory PersonalizationState.fromJson(Map<String, dynamic> json) {
    return PersonalizationState(
      compressorActive: json['compressorActive'] ?? false,
      suspensionLevel: (json['suspensionLevel'] ?? 0.0).toDouble(),
      valveActive: json['valveActive'] ?? false,
      lumbarCompressorActive: json['lumbarCompressorActive'] ?? false,
      valve1Active: json['valve1Active'] ?? false,
      valve2Active: json['valve2Active'] ?? false,
      heater1Active: json['heater1Active'] ?? false,
      heater2Active: json['heater2Active'] ?? false,
      fanOn: json['fanOn'] ?? false,
    );
  }

  bool isEqualTo(PersonalizationState other) {
    return compressorActive == other.compressorActive &&
        suspensionLevel == other.suspensionLevel &&
        valveActive == other.valveActive &&
        lumbarCompressorActive == other.lumbarCompressorActive &&
        valve1Active == other.valve1Active &&
        valve2Active == other.valve2Active &&
        heater1Active == other.heater1Active &&
        heater2Active == other.heater2Active &&
        fanOn == other.fanOn;
  }

  static Future<void> saveToLocal(PersonalizationState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_personalization', jsonEncode(state.toJson()));
  }

  static Future<PersonalizationState?> loadFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString('local_personalization');
    if (jsonStr == null) return null;
    return PersonalizationState.fromJson(jsonDecode(jsonStr));
  }
}