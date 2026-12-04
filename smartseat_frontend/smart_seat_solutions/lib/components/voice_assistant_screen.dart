










// import 'dart:async';
// import 'dart:convert';
//
// import 'package:flutter/material.dart';
// import 'package:speech_to_text/speech_to_text.dart' as stt;
// import 'package:flutter_tts/flutter_tts.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
// import 'package:string_similarity/string_similarity.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
//
// class VoiceAssistantScreen extends StatefulWidget {
//   final bool isDark;
//   final MQTTService mqttService;
//   final bool mqttConnected;
//
//   // Climate control states
//   final bool heater1Active;
//   final bool heater2Active;
//   final bool fanOn;
//
//   // Lumbar control states
//   final bool lumbarCompressorActive;
//   final bool valve1Active;
//   final bool valve2Active;
//
//   // Climate control callbacks
//   final Function(bool) onHeater1Toggle;
//   final Function(bool) onHeater2Toggle;
//   final Function(bool) onFanToggle;
//
//   // Lumbar control callbacks
//   final Function(bool) onLumbarCompressorToggle;
//   final Function(bool) onValve1Toggle;
//   final Function(bool) onValve2Toggle;
//
//   // NEW: Lumbar level notifier
//   final ValueNotifier<int> lumbarLevelNotifier;
//
//   const VoiceAssistantScreen({
//     Key? key,
//     required this.isDark,
//     required this.mqttService,
//     required this.mqttConnected,
//     required this.onHeater1Toggle,
//     required this.onHeater2Toggle,
//     required this.onFanToggle,
//     required this.heater1Active,
//     required this.heater2Active,
//     required this.fanOn,
//     required this.lumbarCompressorActive,
//     required this.valve1Active,
//     required this.valve2Active,
//     required this.onLumbarCompressorToggle,
//     required this.onValve1Toggle,
//     required this.onValve2Toggle,
//     required this.lumbarLevelNotifier,
//   }) : super(key: key);
//
//   @override
//   State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
// }
//
// class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
//   late stt.SpeechToText _speech;
//   late FlutterTts _flutterTts;
//   final LanguageIdentifier _languageIdentifier = LanguageIdentifier(confidenceThreshold: 0.5);
//
//   bool _isAssistantActive = false;
//   bool _isListening = false;
//   bool _speechAvailable = false;
//
//   String _recognizedText = '';
//   String _replyText = '';
//   String _detectedLanguage = 'en';
//   List<Map<String, String>> _chatHistory = [];
//
//
//   @override
//   void initState() {
//     super.initState();
//     _speech = stt.SpeechToText();
//     _flutterTts = FlutterTts();
//     _initializeAll();
//   }
//
//   Future<void> _initializeAll() async {
//     await _initPermissions();
//     await _initializeSpeech();
//     _setupTtsHandlers();
//   }
//
//   Future<void> _initPermissions() async {
//     await [
//       Permission.microphone,
//       Permission.bluetooth,
//       Permission.bluetoothScan,
//       Permission.bluetoothConnect,
//       Permission.location,
//     ].request();
//   }
//
//   Future<void> _initializeSpeech() async {
//     _speechAvailable = await _speech.initialize(
//       onStatus: _onSpeechStatus,
//       onError: _onSpeechError,
//     );
//     setState(() {});
//   }
//
//   void _onSpeechStatus(String status) {
//     debugPrint('Speech status: $status');
//     if (status == "listening") {
//       setState(() {
//         _isListening = true;
//         _isAssistantActive = true;
//       });
//     } else if (status == "done" || status == "notListening") {
//       setState(() {
//         _isListening = false;
//         _isAssistantActive = false;
//       });
//     }
//   }
//
//   void _onSpeechError(dynamic error) {
//     debugPrint('Speech error: ${error.errorMsg ?? error.toString()}');
//     setState(() {
//       _isListening = false;
//       _isAssistantActive = false;
//     });
//   }
//
//   void _setupTtsHandlers() {
//     _flutterTts.setStartHandler(() {
//       setState(() => _isListening = false);
//     });
//     _flutterTts.setCompletionHandler(() {
//       setState(() => _isListening = false);
//     });
//     _flutterTts.setErrorHandler((err) {
//       debugPrint("TTS Error: $err");
//       setState(() => _isListening = false);
//     });
//   }
//
//   @override
//   void dispose() {
//     _speech.stop();
//     _flutterTts.stop();
//     super.dispose();
//   }
//
//   Future<void> _startListening() async {
//     if (!_speechAvailable) {
//       _speechAvailable = await _speech.initialize(
//         onStatus: _onSpeechStatus,
//         onError: _onSpeechError,
//       );
//       if (!_speechAvailable) {
//         setState(() => _replyText = "Speech recognition not available");
//         return;
//       }
//     }
//
//     await _flutterTts.stop();
//
//     setState(() {
//       _isListening = true;
//       _recognizedText = '';
//       _replyText = '';
//       _isAssistantActive = true;
//     });
//
//     String locale = _detectedLanguage.startsWith('hi') ? 'hi_IN' : 'en_US';
//
//     debugPrint("🎧 Listening...");
//     await _speech.listen(
//       listenFor: const Duration(seconds: 60),
//       pauseFor: const Duration(seconds: 20),
//       localeId: locale,
//       partialResults: true,
//       onResult: (result) async {
//         if (!mounted) return;
//         setState(() => _recognizedText = result.recognizedWords);
//         debugPrint("📢 Heard: ${result.recognizedWords}");
//         if (result.finalResult && _recognizedText.isNotEmpty) {
//           final lang = await _detectLanguage(_recognizedText);
//           setState(() => _detectedLanguage = lang);
//           await _processCommand(_recognizedText, lang);
//           // Ensure flags reset after processing command
//           setState(() {
//             _isListening = false;
//             _isAssistantActive = false;
//           });
//         }
//       },
//     );
//   }
//
//   Future<String> _detectLanguage(String text) async {
//     try {
//       final language = await _languageIdentifier.identifyLanguage(text);
//       debugPrint("Detected Language: $language");
//       return language;
//     } catch (e) {
//       debugPrint("Language detection failed: $e");
//       return 'en';
//     }
//   }
//
//   Future<void> _assistantSay(String text) async {
//     await _speech.stop();
//     setState(() {
//       _replyText = text;
//       if (_recognizedText.isNotEmpty) {
//         _chatHistory.add({'user': _recognizedText, 'assistant': text});
//       }
//     });
//     final ttsLang = _detectedLanguage.startsWith('hi') ? 'hi-IN' : 'en-US';
//     await _flutterTts.setLanguage(ttsLang);
//     await _flutterTts.setSpeechRate(0.45);
//     await _flutterTts.speak(text);
//   }
//
//   Future<int?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     final int? userId = prefs.getInt('userId') ?? 0;
//     return userId;
//   }
//
//   Future<void> publishJsonMessage(String topic, bool value) async {
//     if (!widget.mqttConnected) return;
//
//     final userId = await getUserId();
//     final message = jsonEncode({
//       "userId": userId,
//       "value": value ? 1 : 0,
//       "timestamp": DateTime.now().toIso8601String(),
//       "VoiceAssistant": true
//     });
//     await widget.mqttService.publishMessage(topic, message);
//   }
//
//   // NEW: Publish lumbar level adjustment
//   Future<void> _publishLumbarAdjustment(int level) async {
//     if (!widget.mqttConnected) return;
//
//     final userId = await getUserId();
//     final message = jsonEncode({
//       "userId": userId,
//       "value": level,
//       "timestamp": DateTime.now().toIso8601String(),
//       "VoiceAssistant": true
//     });
//     await widget.mqttService.publishMessage(
//       'seat/lumbar/compressor2/adjustment',
//       message,
//     );
//   }
//
//   String? _extractCommand(String input, Map<String, List<String>> commands, {double threshold = 0.65}) {
//     input = input.toLowerCase();
//     String? bestKey;
//     double bestScore = threshold;
//     for (var entry in commands.entries) {
//       for (String variant in entry.value) {
//         final phrase = variant.toLowerCase();
//         if (input.contains(phrase)) {
//           return entry.key;
//         }
//         double score = StringSimilarity.compareTwoStrings(input, phrase);
//         if (score > bestScore) {
//           bestScore = score;
//           bestKey = entry.key;
//         }
//         for (int i = 0; i <= input.length - phrase.length; i++) {
//           final sub = input.substring(i, i + phrase.length);
//           double partialScore = StringSimilarity.compareTwoStrings(sub, phrase);
//           if (partialScore > bestScore) {
//             bestScore = partialScore;
//             bestKey = entry.key;
//           }
//         }
//       }
//     }
//     return bestKey;
//   }
//
//   Future<void> _processCommand(String text, String language) async {
//     debugPrint("🧩 Processing command: $text");
//     String reply = '';
//
//     final commands = <String, List<String>>{
//       // Climate controls
//       'fanOn': ['turn on fan', 'fan on', 'switch on fan', 'activate fan'],
//       'fanOff': ['turn off fan', 'fan off', 'switch off fan', 'stop fan'],
//       'heater1On': ['turn on heater one', 'heater one on', 'heater 1 on', 'start heater one', 'heater low on', 'low heater on'],
//       'heater1Off': ['turn off heater one', 'heater one off', 'heater 1 off', 'stop heater one', 'heater low off', 'low heater off'],
//       'heater2On': ['turn on heater two', 'heater two on', 'heater 2 on', 'start heater two', 'heater high on', 'high heater on'],
//       'heater2Off': ['turn off heater two', 'heater two off', 'heater 2 off', 'stop heater two', 'heater high off', 'high heater off'],
//
//       // Lumbar controls
//       'lumbarOn': ['turn on lumbar', 'lumbar on', 'activate lumbar compressor', 'start lumbar compressor', 'lumbar start', 'compressor on' ,'number one'],
//       'lumbarOff': ['turn off lumbar', 'lumbar off', 'deactivate lumbar compressor', 'stop lumbar compressor','lumbar stop','compressor off'],
//       'valve1On': ['turn on valve one', 'valve one on', 'activate valve 1', 'start valve 1' , 'vol 1 on' , 'vol one on', 'lumbar release','start vol 1'],
//       'valve1Off': ['turn off valve one', 'valve one off', 'deactivate valve 1', 'stop valve 1', 'vol 1 of' , 'vol one off', 'stop vol 1'],
//       'valve2On': ['turn on valve two', 'valve two on', 'activate valve 2', 'start valve 2','lumbar valve on','vol 2 on','start vol 2', ],
//       'valve2Off': ['turn off valve two', 'valve two off', 'deactivate valve 2', 'stop valve 2','vol 2 of' , 'vol 2 off','stop vol 2'],
//
//       // NEW: Lumbar level commands (0-5)
//       'lumbarSet0': ['lumbar set level 0', 'set 0', 'lumbar set level zero', 'set level zero', 'lumbar level zero','set level 0','set zero' ],
//       'lumbarSet1': ['lumbar set level 1', 'set 1', 'lumbar set level one', 'lumbar set level on', 'set level one', 'lumbar level one','set level 1','set one'],
//       'lumbarSet2': ['lumbar set level 2', 'set 2', 'lumbar set level two', 'lumbar set level to', 'lumbar set level too', 'set level two', 'lumbar level two','set level 2','set two','set to'],
//       'lumbarSet3': ['lumbar set level 3', 'set 3', 'lumbar set level three', 'set level three', 'lumbar level three', 'set level 3','set three'],
//       'lumbarSet4': ['lumbar set level 4', 'set 4', 'lumbar set level four', 'set level four', 'lumbar level four','set level 4','set four'],
//       'lumbarSet5': ['lumbar set level 5', 'set 5', 'lumbar set level five', 'set level five', 'lumbar level five','set level 5','set five'],
//     };
//
//     String? result = _extractCommand(text, commands);
//
//     switch (result) {
//     // Climate commands
//       case 'fanOn':
//         if (widget.fanOn) {
//           reply = language.startsWith('hi') ? "फैन पहले से चालू है।" : "Fan is already on.";
//         } else {
//           await publishJsonMessage('seat/fan', true);
//           widget.onFanToggle(true);
//           reply = language.startsWith('hi') ? "फैन चालू हो गया है।" : "Fan turned on.";
//         }
//         break;
//       case 'fanOff':
//         if (!widget.fanOn) {
//           reply = language.startsWith('hi') ? "फैन पहले ही बंद है।" : "Fan is already off.";
//         } else {
//           await publishJsonMessage('seat/fan', false);
//           widget.onFanToggle(false);
//           reply = language.startsWith('hi') ? "फैन बंद हो गया है।" : "Fan turned off.";
//         }
//         break;
//       case 'heater1On':
//         if (widget.heater1Active) {
//           reply = language.startsWith('hi') ? "हीटर 1 पहले से चालू है।" : "Heater 1 is already on.";
//         } else {
//           await publishJsonMessage('seat/heater1', true);
//           widget.onHeater1Toggle(true);
//           reply = language.startsWith('hi') ? "हीटर 1 चालू हो गया है।" : "Heater 1 turned on.";
//         }
//         break;
//       case 'heater1Off':
//         if (!widget.heater1Active) {
//           reply = language.startsWith('hi') ? "हीटर 1 पहले ही बंद है।" : "Heater 1 is already off.";
//         } else {
//           await publishJsonMessage('seat/heater1', false);
//           widget.onHeater1Toggle(false);
//           reply = language.startsWith('hi') ? "हीटर 1 बंद हो गया है।" : "Heater 1 turned off.";
//         }
//         break;
//       case 'heater2On':
//         if (widget.heater2Active) {
//           reply = language.startsWith('hi') ? "हीटर 2 पहले से चालू है।" : "Heater 2 is already on.";
//         } else {
//           await publishJsonMessage('seat/heater2', true);
//           widget.onHeater2Toggle(true);
//           reply = language.startsWith('hi') ? "हीटर 2 चालू हो गया है।" : "Heater 2 turned on.";
//         }
//         break;
//       case 'heater2Off':
//         if (!widget.heater2Active) {
//           reply = language.startsWith('hi') ? "हीटर 2 पहले ही बंद है।" : "Heater 2 is already off.";
//         } else {
//           await publishJsonMessage('seat/heater2', false);
//           widget.onHeater2Toggle(false);
//           reply = language.startsWith('hi') ? "हीटर 2 बंद हो गया है।" : "Heater 2 turned off.";
//         }
//         break;
//
//     // Lumbar commands
//     //   case 'lumbarOn':
//     //     if (widget.lumbarCompressorActive) {
//     //       reply = language.startsWith('hi') ? "लंबर पहले से चालू है।" : "Lumbar compressor is already on.";
//     //     } else {
//     //       await publishJsonMessage('seat/lumbar/compressor2', true);
//     //       widget.onLumbarCompressorToggle(true);
//     //       reply = language.startsWith('hi') ? "लंबर चालू हो गया है।" : "Lumbar compressor turned on.";
//     //     }
//     //     break;
//
//       case 'lumbarOn':
//         if (widget.valve1Active || widget.valve2Active) {
//           reply = language.startsWith('hi') ? "पहले वाल्व बंद करें।" : "Please turn off valves first.";
//         } else if (widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "लंबर पहले से चालू है।" : "Lumbar compressor is already on.";
//         } else {
//           await publishJsonMessage('seat/lumbar/compressor2', true);
//           widget.onLumbarCompressorToggle(true);
//           reply = language.startsWith('hi') ? "लंबर चालू हो गया है।" : "Lumbar compressor turned on.";
//         }
//         break;
//       case 'lumbarOff':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "लंबर पहले ही बंद है।" : "Lumbar compressor is already off.";
//         } else {
//           await publishJsonMessage('seat/lumbar/compressor2', false);
//           widget.onLumbarCompressorToggle(false);
//           reply = language.startsWith('hi') ? "लंबर बंद हो गया है।" : "Lumbar compressor turned off.";
//         }
//         break;
//       // case 'valve1On':
//       //   if (widget.valve1Active) {
//       //     reply = language.startsWith('hi') ? "वाल्व 1 पहले से चालू है।" : "Valve 1 is already on.";
//       //   } else {
//       //     await publishJsonMessage('seat/lumbar/valve2', true);
//       //     widget.onValve1Toggle(true);
//       //     reply = language.startsWith('hi') ? "वाल्व 1 चालू हो गया है।" : "Valve 1 turned on.";
//       //   }
//       //   break;
//
//       case 'valve1On':
//         if (widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर बंद करें।" : "Please turn off lumbar first.";
//         } else if (widget.valve1Active) {
//           reply = language.startsWith('hi') ? "वाल्व 1 पहले से चालू है।" : "Valve 1 is already on.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve2', true);
//           widget.onValve1Toggle(true);
//           reply = language.startsWith('hi') ? "वाल्व 1 चालू हो गया है।" : "Valve 1 turned on.";
//         }
//         break;
//       case 'valve1Off':
//         if (!widget.valve1Active) {
//           reply = language.startsWith('hi') ? "वाल्व 1 पहले ही बंद है।" : "Valve 1 is already off.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve2', false);
//           widget.onValve1Toggle(false);
//           reply = language.startsWith('hi') ? "वाल्व 1 बंद हो गया है।" : "Valve 1 turned off.";
//         }
//         break;
//       // case 'valve2On':
//       //   if (widget.valve2Active) {
//       //     reply = language.startsWith('hi') ? "वाल्व 2 पहले से चालू है।" : "Valve 2 is already on.";
//       //   } else {
//       //     await publishJsonMessage('seat/lumbar/valve3', true);
//       //     widget.onValve2Toggle(true);
//       //     reply = language.startsWith('hi') ? "वाल्व 2 चालू हो गया है।" : "Valve 2 turned on.";
//       //   }
//       //   break;
//
//       case 'valve2On':
//         if (widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर बंद करें।" : "Please turn off lumbar first.";
//         } else if (widget.valve2Active) {
//           reply = language.startsWith('hi') ? "वाल्व 2 पहले से चालू है।" : "Valve 2 is already on.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve3', true);
//           widget.onValve2Toggle(true);
//           reply = language.startsWith('hi') ? "वाल्व 2 चालू हो गया है।" : "Valve 2 turned on.";
//         }
//         break;
//       case 'valve2Off':
//         if (!widget.valve2Active) {
//           reply = language.startsWith('hi') ? "वाल्व 2 पहले ही बंद है।" : "Valve 2 is already off.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve3', false);
//           widget.onValve2Toggle(false);
//           reply = language.startsWith('hi') ? "वाल्व 2 बंद हो गया है।" : "Valve 2 turned off.";
//         }
//         break;
//
//     // // NEW: Lumbar level set commands
//     //   case 'lumbarSet0':
//     //     widget.lumbarLevelNotifier.value = 0;
//     //     await _publishLumbarAdjustment(0);
//     //     reply = language.startsWith('hi') ? "लंबर लेवल 0 पर सेट हो गया है।" : "Lumbar level set to 0.";
//     //     break;
//     //   case 'lumbarSet1':
//     //     widget.lumbarLevelNotifier.value = 1;
//     //     await _publishLumbarAdjustment(1);
//     //     reply = language.startsWith('hi') ? "लंबर लेवल 1 पर सेट हो गया है।" : "Lumbar level set to 1.";
//     //     break;
//     //   case 'lumbarSet2':
//     //     widget.lumbarLevelNotifier.value = 2;
//     //     await _publishLumbarAdjustment(2);
//     //     reply = language.startsWith('hi') ? "लंबर लेवल 2 पर सेट हो गया है।" : "Lumbar level set to 2.";
//     //     break;
//     //   case 'lumbarSet3':
//     //     widget.lumbarLevelNotifier.value = 3;
//     //     await _publishLumbarAdjustment(3);
//     //     reply = language.startsWith('hi') ? "लंबर लेवल 3 पर सेट हो गया है।" : "Lumbar level set to 3.";
//     //     break;
//     //   case 'lumbarSet4':
//     //     widget.lumbarLevelNotifier.value = 4;
//     //     await _publishLumbarAdjustment(4);
//     //     reply = language.startsWith('hi') ? "लंबर लेवल 4 पर सेट हो गया है।" : "Lumbar level set to 4.";
//     //     break;
//     //   case 'lumbarSet5':
//     //     widget.lumbarLevelNotifier.value = 5;
//     //     await _publishLumbarAdjustment(5);
//     //     reply = language.startsWith('hi') ? "लंबर लेवल 5 पर सेट हो गया है।" : "Lumbar level set to 5.";
//     //     break;
//
//       case 'lumbarSet0':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "लंबर पहले से बंद है।" : "Lumbar is already off.";
//           // Optionally turn off if not already (though it should be off)
//           await publishJsonMessage('seat/lumbar/compressor2', false);
//           widget.onLumbarCompressorToggle(false);
//         } else {
//           widget.lumbarLevelNotifier.value = 0;
//           await _publishLumbarAdjustment(0);
//           reply = language.startsWith('hi') ? "लंबर लेवल 0 पर सेट हो गया है।" : "Lumbar level set to 0.";
//         }
//         break;
//
//       case 'lumbarSet1':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर चालू करें।" : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 1;
//           await _publishLumbarAdjustment(1);
//           reply = language.startsWith('hi') ? "लंबर लेवल 1 पर सेट हो गया है।" : "Lumbar level set to 1.";
//         }
//         break;
//
//       case 'lumbarSet2':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर चालू करें।" : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 2;
//           await _publishLumbarAdjustment(2);
//           reply = language.startsWith('hi') ? "लंबर लेवल 2 पर सेट हो गया है।" : "Lumbar level set to 2.";
//         }
//         break;
//
//       case 'lumbarSet3':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर चालू करें।" : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 3;
//           await _publishLumbarAdjustment(3);
//           reply = language.startsWith('hi') ? "लंबर लेवल 3 पर सेट हो गया है।" : "Lumbar level set to 3.";
//         }
//         break;
//
//       case 'lumbarSet4':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर चालू करें।" : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 4;
//           await _publishLumbarAdjustment(4);
//           reply = language.startsWith('hi') ? "लंबर लेवल 4 पर सेट हो गया है।" : "Lumbar level set to 4.";
//         }
//         break;
//
//       case 'lumbarSet5':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi') ? "पहले लंबर चालू करें।" : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 5;
//           await _publishLumbarAdjustment(5);
//           reply = language.startsWith('hi') ? "लंबर लेवल 5 पर सेट हो गया है।" : "Lumbar level set to 5.";
//         }
//         break;
//
//       default:
//         reply = language.startsWith('hi') ? "माफ़ कीजिए, मैं यह कमांड नहीं समझ पाया।" : "Sorry, I didn't understand.";
//         break;
//     }
//
//     await _assistantSay(reply);
//
//     setState(() {
//       _isListening = false;
//       _isAssistantActive = false;
//     });
//   }
//
//   Widget _chatHistoryWidget(Color textColor) {
//     return ListView.builder(
//       shrinkWrap: true,
//       itemCount: _chatHistory.length,
//       itemBuilder: (context, idx) {
//         final item = _chatHistory[idx];
//         return Padding(
//           padding: const EdgeInsets.symmetric(vertical: 4),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text("You: ${item['user'] ?? ''}",
//                   style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
//               Text("Assistant: ${item['assistant'] ?? ''}",
//                   style: TextStyle(color: textColor.withOpacity(0.7))),
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//
//     return Scaffold(
//       backgroundColor: widget.isDark ? const Color(0xFF172F48) : Colors.white,
//       body: SafeArea(
//         child: Container(
//           padding: const EdgeInsets.all(18),
//           child: Column(
//             children: [
//               GestureDetector(
//                 onTap: () async {
//                   if (_isListening) {
//                     await _speech.stop();
//                     setState(() {
//                       _isListening = false;
//                       _isAssistantActive = false;
//                     });
//                   } else {
//                     await _assistantSay(_detectedLanguage.startsWith('hi') ? "मैं सुन रहा हूँ।" : "I am listening.");
//                     await _startListening();
//                   }
//                 },
//                 child: AnimatedContainer(
//                   duration: const Duration(milliseconds: 300),
//                   width: _isListening ? 120 : 90,
//                   height: _isListening ? 120 : 90,
//                   decoration: BoxDecoration(
//                     color: _isAssistantActive
//                         ? Colors.greenAccent.withOpacity(0.8)
//                         : Colors.blueAccent.withOpacity(0.25),
//                     shape: BoxShape.circle,
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.blueAccent.withOpacity(_isListening ? 0.8 : 0.2),
//                         blurRadius: _isListening ? 16 : 2,
//                         spreadRadius: 2,
//                       ),
//                     ],
//                   ),
//                   child: Icon(
//                     _isListening ? Icons.mic : Icons.mic_none,
//                     color: _isListening ? Colors.green.shade700 : Colors.blueAccent,
//                     size: _isListening ? 64 : 48,
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 22),
//               Text(
//                 _isListening
//                     ? (_detectedLanguage.startsWith('hi') ? "सुन रहा हूँ..." : "Listening...")
//                     : (_detectedLanguage.startsWith('hi') ? "माइक दबाएँ।" : "Tap mic to start."),
//                 style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 12),
//               if (_recognizedText.isNotEmpty)
//                 Text("You: $_recognizedText", style: TextStyle(color: textColor, fontSize: 16)),
//               const SizedBox(height: 8),
//               if (_replyText.isNotEmpty)
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     const Icon(Icons.volume_up, color: Colors.blueAccent),
//                     const SizedBox(width: 8),
//                     Flexible(
//                       child: Text(
//                         _replyText,
//                         style: TextStyle(color: textColor, fontSize: 16),
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                     ),
//                   ],
//                 ),
//               const Divider(height: 20),
//               Expanded(child: _chatHistoryWidget(textColor)),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

//
// import 'dart:async';
// import 'dart:convert';
// import 'dart:math';
//
// import 'package:flutter/material.dart';
// import 'package:speech_to_text/speech_to_text.dart' as stt;
// import 'package:flutter_tts/flutter_tts.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
// import 'package:string_similarity/string_similarity.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';
//
// class VoiceAssistantScreen extends StatefulWidget {
//   final bool isDark;
//   final MQTTService mqttService;
//   final bool mqttConnected;
//
//   // Climate control states
//   final bool heater1Active;
//   final bool heater2Active;
//   final bool fanOn;
//
//   // Lumbar control states
//   final bool lumbarCompressorActive;
//   final bool valve1Active;
//   final bool valve2Active;
//
//   // Climate control callbacks
//   final Function(bool) onHeater1Toggle;
//   final Function(bool) onHeater2Toggle;
//   final Function(bool) onFanToggle;
//
//   // Lumbar control callbacks
//   final Function(bool) onLumbarCompressorToggle;
//   final Function(bool) onValve1Toggle;
//   final Function(bool) onValve2Toggle;
//
//   // NEW: Lumbar level notifier
//   final ValueNotifier<int> lumbarLevelNotifier;
//
//   const VoiceAssistantScreen({
//     Key? key,
//     required this.isDark,
//     required this.mqttService,
//     required this.mqttConnected,
//     required this.onHeater1Toggle,
//     required this.onHeater2Toggle,
//     required this.onFanToggle,
//     required this.heater1Active,
//     required this.heater2Active,
//     required this.fanOn,
//     required this.lumbarCompressorActive,
//     required this.valve1Active,
//     required this.valve2Active,
//     required this.onLumbarCompressorToggle,
//     required this.onValve1Toggle,
//     required this.onValve2Toggle,
//     required this.lumbarLevelNotifier,
//   }) : super(key: key);
//
//   @override
//   State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
// }
//
// class _VoiceAssistantScreenState extends State<VoiceAssistantScreen>
//     with TickerProviderStateMixin {
//   late stt.SpeechToText _speech;
//   late FlutterTts _flutterTts;
//   final LanguageIdentifier _languageIdentifier =
//   LanguageIdentifier(confidenceThreshold: 0.5);
//
//   bool _isAssistantActive = false;
//   bool _isListening = false;
//   bool _speechAvailable = false;
//
//   String _recognizedText = '';
//   String _replyText = '';
//   String _detectedLanguage = 'en';
//   List<Map<String, String>> _chatHistory = [];
//
//   // Animation controllers
//   late AnimationController _micPulseController;
//   late AnimationController _statusCardsController;
//   late Animation<double> _micPulseAnimation;
//
//   @override
//   void initState() {
//     super.initState();
//     _speech = stt.SpeechToText();
//     _flutterTts = FlutterTts();
//     _initializeAll();
//
//     // Initialize animation controllers
//     _micPulseController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1000),
//     );
//
//     _micPulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
//       CurvedAnimation(parent: _micPulseController, curve: Curves.easeInOut),
//     );
//
//     _statusCardsController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     )..repeat(reverse: true);
//   }
//
//   Future<void> _initializeAll() async {
//     await _initPermissions();
//     await _initializeSpeech();
//     _setupTtsHandlers();
//   }
//
//   Future<void> _initPermissions() async {
//     await [
//       Permission.microphone,
//       Permission.bluetooth,
//       Permission.bluetoothScan,
//       Permission.bluetoothConnect,
//       Permission.location,
//     ].request();
//   }
//
//   Future<void> _initializeSpeech() async {
//     _speechAvailable = await _speech.initialize(
//       onStatus: _onSpeechStatus,
//       onError: _onSpeechError,
//     );
//     setState(() {});
//   }
//
//   void _onSpeechStatus(String status) {
//     debugPrint('Speech status: $status');
//     if (status == "listening") {
//       setState(() {
//         _isListening = true;
//         _isAssistantActive = true;
//       });
//       _micPulseController.repeat(reverse: true);
//     } else if (status == "done" || status == "notListening") {
//       setState(() {
//         _isListening = false;
//         _isAssistantActive = false;
//       });
//       _micPulseController.stop();
//       _micPulseController.reset();
//     }
//   }
//
//   void _onSpeechError(dynamic error) {
//     debugPrint('Speech error: ${error.errorMsg ?? error.toString()}');
//     setState(() {
//       _isListening = false;
//       _isAssistantActive = false;
//     });
//     _micPulseController.stop();
//     _micPulseController.reset();
//   }
//
//   void _setupTtsHandlers() {
//     _flutterTts.setStartHandler(() {
//       setState(() => _isListening = false);
//     });
//     _flutterTts.setCompletionHandler(() {
//       setState(() => _isListening = false);
//     });
//     _flutterTts.setErrorHandler((err) {
//       debugPrint("TTS Error: $err");
//       setState(() => _isListening = false);
//     });
//   }
//
//   @override
//   void dispose() {
//     _speech.stop();
//     _flutterTts.stop();
//     _micPulseController.dispose();
//     _statusCardsController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _startListening() async {
//     if (!_speechAvailable) {
//       _speechAvailable = await _speech.initialize(
//         onStatus: _onSpeechStatus,
//         onError: _onSpeechError,
//       );
//       if (!_speechAvailable) {
//         setState(() => _replyText = "Speech recognition not available");
//         return;
//       }
//     }
//
//     await _flutterTts.stop();
//
//     setState(() {
//       _isListening = true;
//       _recognizedText = '';
//       _replyText = '';
//       _isAssistantActive = true;
//     });
//
//     _micPulseController.repeat(reverse: true);
//
//     String locale = _detectedLanguage.startsWith('hi') ? 'hi_IN' : 'en_US';
//
//     debugPrint("🎧 Listening...");
//     await _speech.listen(
//       listenFor: const Duration(seconds: 60),
//       pauseFor: const Duration(seconds: 20),
//       localeId: locale,
//       partialResults: true,
//       onResult: (result) async {
//         if (!mounted) return;
//         setState(() => _recognizedText = result.recognizedWords);
//         debugPrint("📢 Heard: ${result.recognizedWords}");
//         if (result.finalResult && _recognizedText.isNotEmpty) {
//           final lang = await _detectLanguage(_recognizedText);
//           setState(() => _detectedLanguage = lang);
//           await _processCommand(_recognizedText, lang);
//           // Ensure flags reset after processing command
//           setState(() {
//             _isListening = false;
//             _isAssistantActive = false;
//           });
//           _micPulseController.stop();
//           _micPulseController.reset();
//         }
//       },
//     );
//   }
//
//   Future<String> _detectLanguage(String text) async {
//     try {
//       final language = await _languageIdentifier.identifyLanguage(text);
//       debugPrint("Detected Language: $language");
//       return language;
//     } catch (e) {
//       debugPrint("Language detection failed: $e");
//       return 'en';
//     }
//   }
//
//   Future<void> _assistantSay(String text) async {
//     await _speech.stop();
//     setState(() {
//       _replyText = text;
//       if (_recognizedText.isNotEmpty) {
//         _chatHistory.add({'user': _recognizedText, 'assistant': text});
//       }
//     });
//     final ttsLang = _detectedLanguage.startsWith('hi') ? 'hi-IN' : 'en-US';
//     await _flutterTts.setLanguage(ttsLang);
//     await _flutterTts.setSpeechRate(0.45);
//     await _flutterTts.speak(text);
//   }
//
//   Future<int?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     final int? userId = prefs.getInt('userId') ?? 0;
//     return userId;
//   }
//
//   Future<void> publishJsonMessage(String topic, bool value) async {
//     if (!widget.mqttConnected) return;
//
//     final userId = await getUserId();
//     final message = jsonEncode({
//       "userId": userId,
//       "value": value ? 1 : 0,
//       "timestamp": DateTime.now().toIso8601String(),
//       "VoiceAssistant": true
//     });
//     await widget.mqttService.publishMessage(topic, message);
//   }
//
//   // NEW: Publish lumbar level adjustment
//   Future<void> _publishLumbarAdjustment(int level) async {
//     if (!widget.mqttConnected) return;
//
//     final userId = await getUserId();
//     final message = jsonEncode({
//       "userId": userId,
//       "value": level,
//       "timestamp": DateTime.now().toIso8601String(),
//       "VoiceAssistant": true
//     });
//     await widget.mqttService.publishMessage(
//       'seat/lumbar/compressor2/adjustment',
//       message,
//     );
//   }
//
//   String? _extractCommand(String input, Map<String, List<String>> commands,
//       {double threshold = 0.65}) {
//     input = input.toLowerCase();
//     String? bestKey;
//     double bestScore = threshold;
//     for (var entry in commands.entries) {
//       for (String variant in entry.value) {
//         final phrase = variant.toLowerCase();
//         if (input.contains(phrase)) {
//           return entry.key;
//         }
//         double score = StringSimilarity.compareTwoStrings(input, phrase);
//         if (score > bestScore) {
//           bestScore = score;
//           bestKey = entry.key;
//         }
//         for (int i = 0; i <= input.length - phrase.length; i++) {
//           final sub = input.substring(i, i + phrase.length);
//           double partialScore =
//           StringSimilarity.compareTwoStrings(sub, phrase);
//           if (partialScore > bestScore) {
//             bestScore = partialScore;
//             bestKey = entry.key;
//           }
//         }
//       }
//     }
//     return bestKey;
//   }
//
//   Future<void> _processCommand(String text, String language) async {
//     debugPrint("🧩 Processing command: $text");
//     String reply = '';
//
//     final commands = <String, List<String>>{
//       // Climate controls
//       'fanOn': ['turn on fan', 'fan on', 'switch on fan', 'activate fan'],
//       'fanOff': ['turn off fan', 'fan off', 'switch off fan', 'stop fan'],
//       'heater1On': [
//         'turn on heater one',
//         'heater one on',
//         'heater 1 on',
//         'start heater one',
//         'heater low on',
//         'low heater on'
//       ],
//       'heater1Off': [
//         'turn off heater one',
//         'heater one off',
//         'heater 1 off',
//         'stop heater one',
//         'heater low off',
//         'low heater off'
//       ],
//       'heater2On': [
//         'turn on heater two',
//         'heater two on',
//         'heater 2 on',
//         'start heater two',
//         'heater high on',
//         'high heater on'
//       ],
//       'heater2Off': [
//         'turn off heater two',
//         'heater two off',
//         'heater 2 off',
//         'stop heater two',
//         'heater high off',
//         'high heater off'
//       ],
//
//       // Lumbar controls
//       'lumbarOn': [
//         'turn on lumbar',
//         'lumbar on',
//         'activate lumbar compressor',
//         'start lumbar compressor',
//         'lumbar start',
//         'compressor on',
//         'number one'
//       ],
//       'lumbarOff': [
//         'turn off lumbar',
//         'lumbar off',
//         'deactivate lumbar compressor',
//         'stop lumbar compressor',
//         'lumbar stop',
//         'compressor off'
//       ],
//       'valve1On': [
//         'turn on valve one',
//         'valve one on',
//         'activate valve 1',
//         'start valve 1',
//         'vol 1 on',
//         'vol one on',
//         'lumbar release',
//         'start vol 1'
//       ],
//       'valve1Off': [
//         'turn off valve one',
//         'valve one off',
//         'deactivate valve 1',
//         'stop valve 1',
//         'vol 1 of',
//         'vol one off',
//         'stop vol 1'
//       ],
//       'valve2On': [
//         'turn on valve two',
//         'valve two on',
//         'activate valve 2',
//         'start valve 2',
//         'lumbar valve on',
//         'vol 2 on',
//         'start vol 2',
//       ],
//       'valve2Off': [
//         'turn off valve two',
//         'valve two off',
//         'deactivate valve 2',
//         'stop valve 2',
//         'vol 2 of',
//         'vol 2 off',
//         'stop vol 2'
//       ],
//
//       // NEW: Lumbar level commands (0-5)
//       'lumbarSet0': [
//         'lumbar set level 0',
//         'set 0',
//         'lumbar set level zero',
//         'set level zero',
//         'lumbar level zero',
//         'set level 0',
//         'set zero'
//       ],
//       'lumbarSet1': [
//         'lumbar set level 1',
//         'set 1',
//         'lumbar set level one',
//         'lumbar set level on',
//         'set level one',
//         'lumbar level one',
//         'set level 1',
//         'set one'
//       ],
//       'lumbarSet2': [
//         'lumbar set level 2',
//         'set 2',
//         'lumbar set level two',
//         'lumbar set level to',
//         'lumbar set level too',
//         'set level two',
//         'lumbar level two',
//         'set level 2',
//         'set two',
//         'set to'
//       ],
//       'lumbarSet3': [
//         'lumbar set level 3',
//         'set 3',
//         'lumbar set level three',
//         'set level three',
//         'lumbar level three',
//         'set level 3',
//         'set three'
//       ],
//       'lumbarSet4': [
//         'lumbar set level 4',
//         'set 4',
//         'lumbar set level four',
//         'set level four',
//         'lumbar level four',
//         'set level 4',
//         'set four'
//       ],
//       'lumbarSet5': [
//         'lumbar set level 5',
//         'set 5',
//         'lumbar set level five',
//         'set level five',
//         'lumbar level five',
//         'set level 5',
//         'set five'
//       ],
//     };
//
//     String? result = _extractCommand(text, commands);
//
//     switch (result) {
//     // Climate commands
//       case 'fanOn':
//         if (widget.fanOn) {
//           reply = language.startsWith('hi')
//               ? "फैन पहले से चालू है।"
//               : "Fan is already on.";
//         } else {
//           await publishJsonMessage('seat/fan', true);
//           widget.onFanToggle(true);
//           reply = language.startsWith('hi')
//               ? "फैन चालू हो गया है।"
//               : "Fan turned on.";
//         }
//         break;
//       case 'fanOff':
//         if (!widget.fanOn) {
//           reply = language.startsWith('hi')
//               ? "फैन पहले ही बंद है।"
//               : "Fan is already off.";
//         } else {
//           await publishJsonMessage('seat/fan', false);
//           widget.onFanToggle(false);
//           reply = language.startsWith('hi')
//               ? "फैन बंद हो गया है।"
//               : "Fan turned off.";
//         }
//         break;
//       case 'heater1On':
//         if (widget.heater1Active) {
//           reply = language.startsWith('hi')
//               ? "हीटर 1 पहले से चालू है।"
//               : "Heater 1 is already on.";
//         } else {
//           await publishJsonMessage('seat/heater1', true);
//           widget.onHeater1Toggle(true);
//           reply = language.startsWith('hi')
//               ? "हीटर 1 चालू हो गया है।"
//               : "Heater 1 turned on.";
//         }
//         break;
//       case 'heater1Off':
//         if (!widget.heater1Active) {
//           reply = language.startsWith('hi')
//               ? "हीटर 1 पहले ही बंद है।"
//               : "Heater 1 is already off.";
//         } else {
//           await publishJsonMessage('seat/heater1', false);
//           widget.onHeater1Toggle(false);
//           reply = language.startsWith('hi')
//               ? "हीटर 1 बंद हो गया है।"
//               : "Heater 1 turned off.";
//         }
//         break;
//       case 'heater2On':
//         if (widget.heater2Active) {
//           reply = language.startsWith('hi')
//               ? "हीटर 2 पहले से चालू है।"
//               : "Heater 2 is already on.";
//         } else {
//           await publishJsonMessage('seat/heater2', true);
//           widget.onHeater2Toggle(true);
//           reply = language.startsWith('hi')
//               ? "हीटर 2 चालू हो गया है।"
//               : "Heater 2 turned on.";
//         }
//         break;
//       case 'heater2Off':
//         if (!widget.heater2Active) {
//           reply = language.startsWith('hi')
//               ? "हीटर 2 पहले ही बंद है।"
//               : "Heater 2 is already off.";
//         } else {
//           await publishJsonMessage('seat/heater2', false);
//           widget.onHeater2Toggle(false);
//           reply = language.startsWith('hi')
//               ? "हीटर 2 बंद हो गया है।"
//               : "Heater 2 turned off.";
//         }
//         break;
//
//     // Lumbar commands
//       case 'lumbarOn':
//         if (widget.valve1Active || widget.valve2Active) {
//           reply = language.startsWith('hi')
//               ? "पहले वाल्व बंद करें।"
//               : "Please turn off valves first.";
//         } else if (widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "लंबर पहले से चालू है।"
//               : "Lumbar compressor is already on.";
//         } else {
//           await publishJsonMessage('seat/lumbar/compressor2', true);
//           widget.onLumbarCompressorToggle(true);
//           reply = language.startsWith('hi')
//               ? "लंबर चालू हो गया है।"
//               : "Lumbar compressor turned on.";
//         }
//         break;
//       case 'lumbarOff':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "लंबर पहले ही बंद है।"
//               : "Lumbar compressor is already off.";
//         } else {
//           await publishJsonMessage('seat/lumbar/compressor2', false);
//           widget.onLumbarCompressorToggle(false);
//           reply = language.startsWith('hi')
//               ? "लंबर बंद हो गया है।"
//               : "Lumbar compressor turned off.";
//         }
//         break;
//
//       case 'valve1On':
//         if (widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर बंद करें।"
//               : "Please turn off lumbar first.";
//         } else if (widget.valve1Active) {
//           reply = language.startsWith('hi')
//               ? "वाल्व 1 पहले से चालू है।"
//               : "Valve 1 is already on.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve2', true);
//           widget.onValve1Toggle(true);
//           reply = language.startsWith('hi')
//               ? "वाल्व 1 चालू हो गया है।"
//               : "Valve 1 turned on.";
//         }
//         break;
//       case 'valve1Off':
//         if (!widget.valve1Active) {
//           reply = language.startsWith('hi')
//               ? "वाल्व 1 पहले ही बंद है।"
//               : "Valve 1 is already off.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve2', false);
//           widget.onValve1Toggle(false);
//           reply = language.startsWith('hi')
//               ? "वाल्व 1 बंद हो गया है।"
//               : "Valve 1 turned off.";
//         }
//         break;
//
//       case 'valve2On':
//         if (widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर बंद करें।"
//               : "Please turn off lumbar first.";
//         } else if (widget.valve2Active) {
//           reply = language.startsWith('hi')
//               ? "वाल्व 2 पहले से चालू है।"
//               : "Valve 2 is already on.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve3', true);
//           widget.onValve2Toggle(true);
//           reply = language.startsWith('hi')
//               ? "वाल्व 2 चालू हो गया है।"
//               : "Valve 2 turned on.";
//         }
//         break;
//       case 'valve2Off':
//         if (!widget.valve2Active) {
//           reply = language.startsWith('hi')
//               ? "वाल्व 2 पहले ही बंद है।"
//               : "Valve 2 is already off.";
//         } else {
//           await publishJsonMessage('seat/lumbar/valve3', false);
//           widget.onValve2Toggle(false);
//           reply = language.startsWith('hi')
//               ? "वाल्व 2 बंद हो गया है।"
//               : "Valve 2 turned off.";
//         }
//         break;
//
//       case 'lumbarSet0':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "लंबर पहले से बंद है।"
//               : "Lumbar is already off.";
//           await publishJsonMessage('seat/lumbar/compressor2', false);
//           widget.onLumbarCompressorToggle(false);
//         } else {
//           widget.lumbarLevelNotifier.value = 0;
//           await _publishLumbarAdjustment(0);
//           reply = language.startsWith('hi')
//               ? "लंबर लेवल 0 पर सेट हो गया है।"
//               : "Lumbar level set to 0.";
//         }
//         break;
//
//       case 'lumbarSet1':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर चालू करें।"
//               : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 1;
//           await _publishLumbarAdjustment(1);
//           reply = language.startsWith('hi')
//               ? "लंबर लेवल 1 पर सेट हो गया है।"
//               : "Lumbar level set to 1.";
//         }
//         break;
//
//       case 'lumbarSet2':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर चालू करें।"
//               : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 2;
//           await _publishLumbarAdjustment(2);
//           reply = language.startsWith('hi')
//               ? "लंबर लेवल 2 पर सेट हो गया है।"
//               : "Lumbar level set to 2.";
//         }
//         break;
//
//       case 'lumbarSet3':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर चालू करें।"
//               : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 3;
//           await _publishLumbarAdjustment(3);
//           reply = language.startsWith('hi')
//               ? "लंबर लेवल 3 पर सेट हो गया है।"
//               : "Lumbar level set to 3.";
//         }
//         break;
//
//       case 'lumbarSet4':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर चालू करें।"
//               : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 4;
//           await _publishLumbarAdjustment(4);
//           reply = language.startsWith('hi')
//               ? "लंबर लेवल 4 पर सेट हो गया है।"
//               : "Lumbar level set to 4.";
//         }
//         break;
//
//       case 'lumbarSet5':
//         if (!widget.lumbarCompressorActive) {
//           reply = language.startsWith('hi')
//               ? "पहले लंबर चालू करें।"
//               : "First please turn on the lumbar.";
//         } else {
//           widget.lumbarLevelNotifier.value = 5;
//           await _publishLumbarAdjustment(5);
//           reply = language.startsWith('hi')
//               ? "लंबर लेवल 5 पर सेट हो गया है।"
//               : "Lumbar level set to 5.";
//         }
//         break;
//
//       default:
//         reply = language.startsWith('hi')
//             ? "माफ़ कीजिए, मैं यह कमांड नहीं समझ पाया।"
//             : "Sorry, I didn't understand.";
//         break;
//     }
//
//     await _assistantSay(reply);
//
//     setState(() {
//       _isListening = false;
//       _isAssistantActive = false;
//     });
//   }
//
//   // Helper to get command icon
//   IconData _getCommandIcon(String command) {
//     command = command.toLowerCase();
//     if (command.contains('fan')) return Icons.air;
//     if (command.contains('heater')) return Icons.local_fire_department;
//     if (command.contains('lumbar') || command.contains('compressor'))
//       return Icons.chair_alt_outlined;
//     if (command.contains('valve') || command.contains('vol'))
//       return Icons.toggle_on_outlined;
//     if (command.contains('level') || command.contains('set'))
//       return Icons.tune;
//     return Icons.mic;
//   }
//
//   // Helper to get command color
//   Color _getCommandColor(String command) {
//     command = command.toLowerCase();
//     if (command.contains('fan')) return Colors.blueAccent;
//     if (command.contains('heater')) return Colors.orangeAccent;
//     if (command.contains('lumbar') || command.contains('compressor'))
//       return Colors.purpleAccent;
//     if (command.contains('valve') || command.contains('vol'))
//       return Colors.tealAccent;
//     if (command.contains('level') || command.contains('set'))
//       return Colors.greenAccent;
//     return Colors.blueAccent;
//   }
//
//   // Helper to check if command is "on" type
//   bool _isOnCommand(String text) {
//     text = text.toLowerCase();
//     return text.contains('on') ||
//         text.contains('start') ||
//         text.contains('activate') ||
//         text.contains('turn on') ||
//         text.contains('चालू');
//   }
//
//   // Status Cards Widget
//   Widget _buildStatusCards() {
//     return AnimatedBuilder(
//       animation: _statusCardsController,
//       builder: (context, child) {
//         final glowIntensity = _statusCardsController.value;
//
//         return Container(
//           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 'Current Status',
//                 style: TextStyle(
//                   color: widget.isDark ? Colors.white70 : Colors.black54,
//                   fontSize: 14,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//               const SizedBox(height: 10),
//               Wrap(
//                 spacing: 8,
//                 runSpacing: 8,
//                 children: [
//                   // Fan Status
//                   _AnimatedStatusChip(
//                     icon: Icons.air,
//                     label: 'Fan',
//                     isActive: widget.fanOn,
//                     activeColor: Colors.blueAccent,
//                     isDark: widget.isDark,
//                     glowIntensity: glowIntensity,
//                   ),
//                   // Heater 1 Status
//                   _AnimatedStatusChip(
//                     icon: Icons.local_fire_department,
//                     label: 'Heater 1',
//                     isActive: widget.heater1Active,
//                     activeColor: Colors.orangeAccent,
//                     isDark: widget.isDark,
//                     glowIntensity: glowIntensity,
//                   ),
//                   // Heater 2 Status
//                   _AnimatedStatusChip(
//                     icon: Icons.local_fire_department,
//                     label: 'Heater 2',
//                     isActive: widget.heater2Active,
//                     activeColor: Colors.deepOrangeAccent,
//                     isDark: widget.isDark,
//                     glowIntensity: glowIntensity,
//                   ),
//                   // Lumbar Compressor Status
//                   _AnimatedStatusChip(
//                     icon: Icons.chair_alt_outlined,
//                     label: 'Lumbar',
//                     isActive: widget.lumbarCompressorActive,
//                     activeColor: Colors.purpleAccent,
//                     isDark: widget.isDark,
//                     glowIntensity: glowIntensity,
//                     extraLabel: widget.lumbarCompressorActive
//                         ? ' L${widget.lumbarLevelNotifier.value}'
//                         : null,
//                   ),
//                   // Valve 1 Status
//                   _AnimatedStatusChip(
//                     icon: Icons.toggle_on_outlined,
//                     label: 'Valve 1',
//                     isActive: widget.valve1Active,
//                     activeColor: Colors.tealAccent,
//                     isDark: widget.isDark,
//                     glowIntensity: glowIntensity,
//                   ),
//                   // Valve 2 Status
//                   _AnimatedStatusChip(
//                     icon: Icons.toggle_off_outlined,
//                     label: 'Valve 2',
//                     isActive: widget.valve2Active,
//                     activeColor: Colors.cyanAccent,
//                     isDark: widget.isDark,
//                     glowIntensity: glowIntensity,
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   // Animated Chat History Widget
//   Widget _chatHistoryWidget(Color textColor) {
//     if (_chatHistory.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.chat_bubble_outline,
//               size: 48,
//               color: textColor.withOpacity(0.3),
//             ),
//             const SizedBox(height: 12),
//             Text(
//               'No conversation yet',
//               style: TextStyle(
//                 color: textColor.withOpacity(0.5),
//                 fontSize: 14,
//               ),
//             ),
//             const SizedBox(height: 4),
//             Text(
//               'Tap the mic to start',
//               style: TextStyle(
//                 color: textColor.withOpacity(0.3),
//                 fontSize: 12,
//               ),
//             ),
//           ],
//         ),
//       );
//     }
//
//     return ListView.builder(
//       shrinkWrap: true,
//       reverse: true,
//       itemCount: _chatHistory.length,
//       itemBuilder: (context, idx) {
//         final reversedIndex = _chatHistory.length - 1 - idx;
//         final item = _chatHistory[reversedIndex];
//         return _AnimatedChatBubble(
//           userText: item['user'] ?? '',
//           assistantText: item['assistant'] ?? '',
//           isDark: widget.isDark,
//           commandIcon: _getCommandIcon(item['user'] ?? ''),
//           commandColor: _getCommandColor(item['user'] ?? ''),
//           isOnCommand: _isOnCommand(item['user'] ?? ''),
//           index: idx,
//         );
//       },
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//     final cardBg =
//     widget.isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;
//
//     return Scaffold(
//       backgroundColor: widget.isDark ? const Color(0xFF172F48) : Colors.white,
//       body: SafeArea(
//         child: Container(
//           padding: const EdgeInsets.all(18),
//           child: Column(
//             children: [
//               // Animated Microphone Button
//               GestureDetector(
//                 onTap: () async {
//                   if (_isListening) {
//                     await _speech.stop();
//                     setState(() {
//                       _isListening = false;
//                       _isAssistantActive = false;
//                     });
//                     _micPulseController.stop();
//                     _micPulseController.reset();
//                   } else {
//                     await _assistantSay(_detectedLanguage.startsWith('hi')
//                         ? "मैं सुन रहा हूँ।"
//                         : "I am listening.");
//                     await _startListening();
//                   }
//                 },
//                 child: AnimatedBuilder(
//                   animation: _micPulseAnimation,
//                   builder: (context, child) {
//                     final scale =
//                     _isListening ? _micPulseAnimation.value : 1.0;
//
//                     return Transform.scale(
//                       scale: scale,
//                       child: AnimatedContainer(
//                         duration: const Duration(milliseconds: 300),
//                         width: _isListening ? 120 : 90,
//                         height: _isListening ? 120 : 90,
//                         decoration: BoxDecoration(
//                           gradient: _isAssistantActive
//                               ? LinearGradient(
//                             begin: Alignment.topLeft,
//                             end: Alignment.bottomRight,
//                             colors: [
//                               Colors.greenAccent.shade400,
//                               Colors.green.shade600,
//                             ],
//                           )
//                               : LinearGradient(
//                             begin: Alignment.topLeft,
//                             end: Alignment.bottomRight,
//                             colors: [
//                               Colors.blueAccent.shade200,
//                               Colors.blueAccent.shade700,
//                             ],
//                           ),
//                           shape: BoxShape.circle,
//                           boxShadow: [
//                             BoxShadow(
//                               color: _isListening
//                                   ? Colors.greenAccent.withOpacity(0.6)
//                                   : Colors.blueAccent.withOpacity(0.3),
//                               blurRadius: _isListening ? 30 : 10,
//                               spreadRadius: _isListening ? 8 : 2,
//                             ),
//                             if (_isListening)
//                               BoxShadow(
//                                 color: Colors.greenAccent.withOpacity(0.3),
//                                 blurRadius: 50,
//                                 spreadRadius: 15,
//                               ),
//                           ],
//                         ),
//                         child: Stack(
//                           alignment: Alignment.center,
//                           children: [
//                             // Ripple effect when listening
//                             if (_isListening) ...[
//                               _buildRipple(1.3, 0.2),
//                               _buildRipple(1.5, 0.1),
//                             ],
//                             Icon(
//                               _isListening ? Icons.mic : Icons.mic_none,
//                               color: Colors.white,
//                               size: _isListening ? 56 : 42,
//                             ),
//                           ],
//                         ),
//                       ),
//                     );
//                   },
//                 ),
//               ),
//               const SizedBox(height: 16),
//
//               // Status Text
//               AnimatedSwitcher(
//                 duration: const Duration(milliseconds: 300),
//                 child: Text(
//                   _isListening
//                       ? (_detectedLanguage.startsWith('hi')
//                       ? "सुन रहा हूँ..."
//                       : "Listening...")
//                       : (_detectedLanguage.startsWith('hi')
//                       ? "माइक दबाएँ।"
//                       : "Tap mic to start."),
//                   key: ValueKey(_isListening),
//                   style: TextStyle(
//                       color: textColor,
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold),
//                 ),
//               ),
//               const SizedBox(height: 12),
//
//               // Current Recognition Text
//               if (_recognizedText.isNotEmpty)
//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 300),
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: cardBg,
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(
//                       color: Colors.blueAccent.withOpacity(0.3),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.record_voice_over,
//                         color: Colors.blueAccent,
//                         size: 20,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           _recognizedText,
//                           style: TextStyle(color: textColor, fontSize: 15),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               const SizedBox(height: 8),
//
//               // Reply Text with Animation
//               if (_replyText.isNotEmpty)
//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 300),
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: Colors.greenAccent.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(
//                       color: Colors.greenAccent.withOpacity(0.3),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       _AnimatedSpeakerIcon(),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           _replyText,
//                           style: TextStyle(
//                             color: textColor,
//                             fontSize: 15,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//
//               const SizedBox(height: 12),
//
//               // Status Cards
//               _buildStatusCards(),
//
//               const Divider(height: 16),
//
//               // Section Header
//               Row(
//                 children: [
//                   Icon(
//                     Icons.history,
//                     color: textColor.withOpacity(0.6),
//                     size: 18,
//                   ),
//                   const SizedBox(width: 6),
//                   Text(
//                     'Conversation History',
//                     style: TextStyle(
//                       color: textColor.withOpacity(0.6),
//                       fontSize: 13,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
//
//               // Chat History
//               Expanded(child: _chatHistoryWidget(textColor)),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // Build ripple effect widget
//   Widget _buildRipple(double scale, double opacity) {
//     return AnimatedBuilder(
//       animation: _micPulseController,
//       builder: (context, child) {
//         final animScale = 1.0 + (_micPulseController.value * (scale - 1.0));
//         final animOpacity = opacity * (1.0 - _micPulseController.value);
//
//         return Transform.scale(
//           scale: animScale,
//           child: Container(
//             width: 90,
//             height: 90,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               border: Border.all(
//                 color: Colors.greenAccent.withOpacity(animOpacity),
//                 width: 3,
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ============================================================================
// // ANIMATED STATUS CHIP
// // ============================================================================
// class _AnimatedStatusChip extends StatelessWidget {
//   final IconData icon;
//   final String label;
//   final bool isActive;
//   final Color activeColor;
//   final bool isDark;
//   final double glowIntensity;
//   final String? extraLabel;
//
//   const _AnimatedStatusChip({
//     required this.icon,
//     required this.label,
//     required this.isActive,
//     required this.activeColor,
//     required this.isDark,
//     required this.glowIntensity,
//     this.extraLabel,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final cardBg = isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;
//     final textColor = isDark ? Colors.white : Colors.black87;
//
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 300),
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//       decoration: BoxDecoration(
//         color: isActive ? activeColor.withOpacity(0.2) : cardBg,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(
//           color: isActive
//               ? activeColor.withOpacity(0.5 + glowIntensity * 0.3)
//               : Colors.grey.withOpacity(0.3),
//           width: isActive ? 1.5 : 1,
//         ),
//         boxShadow: isActive
//             ? [
//           BoxShadow(
//             color: activeColor.withOpacity(0.2 + glowIntensity * 0.15),
//             blurRadius: 8 + glowIntensity * 6,
//             spreadRadius: 1 + glowIntensity * 2,
//           ),
//         ]
//             : [],
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           // Animated Icon
//           TweenAnimationBuilder<double>(
//             tween: Tween(begin: 0, end: isActive ? 1 : 0),
//             duration: const Duration(milliseconds: 300),
//             builder: (context, value, child) {
//               return Transform.scale(
//                 scale: 0.9 + (value * 0.2),
//                 child: Icon(
//                   icon,
//                   size: 16,
//                   color: isActive
//                       ? activeColor
//                       : (isDark ? Colors.white54 : Colors.black45),
//                 ),
//               );
//             },
//           ),
//           const SizedBox(width: 6),
//           Text(
//             label + (extraLabel ?? ''),
//             style: TextStyle(
//               color: isActive ? activeColor : textColor.withOpacity(0.7),
//               fontSize: 12,
//               fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
//             ),
//           ),
//           const SizedBox(width: 4),
//           // Status indicator dot
//           AnimatedContainer(
//             duration: const Duration(milliseconds: 300),
//             width: 8,
//             height: 8,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: isActive ? activeColor : Colors.grey,
//               boxShadow: isActive
//                   ? [
//                 BoxShadow(
//                   color: activeColor.withOpacity(0.5),
//                   blurRadius: 4,
//                   spreadRadius: 1,
//                 ),
//               ]
//                   : [],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ============================================================================
// // ANIMATED CHAT BUBBLE
// // ============================================================================
// class _AnimatedChatBubble extends StatefulWidget {
//   final String userText;
//   final String assistantText;
//   final bool isDark;
//   final IconData commandIcon;
//   final Color commandColor;
//   final bool isOnCommand;
//   final int index;
//
//   const _AnimatedChatBubble({
//     required this.userText,
//     required this.assistantText,
//     required this.isDark,
//     required this.commandIcon,
//     required this.commandColor,
//     required this.isOnCommand,
//     required this.index,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedChatBubble> createState() => _AnimatedChatBubbleState();
// }
//
// class _AnimatedChatBubbleState extends State<_AnimatedChatBubble>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _scaleAnimation;
//   late Animation<double> _fadeAnimation;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400),
//     );
//
//     _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
//     );
//
//     _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeOut),
//     );
//
//     // Stagger animation based on index
//     Future.delayed(Duration(milliseconds: widget.index * 50), () {
//       if (mounted) {
//         _controller.forward();
//       }
//     });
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
//     final cardBg =
//     widget.isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;
//     final textColor = widget.isDark ? Colors.white : Colors.black87;
//
//     return AnimatedBuilder(
//       animation: _controller,
//       builder: (context, child) {
//         return Transform.scale(
//           scale: _scaleAnimation.value,
//           child: Opacity(
//             opacity: _fadeAnimation.value,
//             child: Container(
//               margin: const EdgeInsets.symmetric(vertical: 6),
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: cardBg,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(
//                   color: widget.commandColor.withOpacity(0.3),
//                 ),
//                 boxShadow: [
//                   BoxShadow(
//                     color: widget.commandColor.withOpacity(0.1),
//                     blurRadius: 8,
//                     spreadRadius: 1,
//                   ),
//                 ],
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // User message row
//                   Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // Command Icon with animation
//                       _AnimatedCommandIcon(
//                         icon: widget.commandIcon,
//                         color: widget.commandColor,
//                         isOn: widget.isOnCommand,
//                       ),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Row(
//                               children: [
//                                 Text(
//                                   "You",
//                                   style: TextStyle(
//                                     color: widget.commandColor,
//                                     fontWeight: FontWeight.bold,
//                                     fontSize: 12,
//                                   ),
//                                 ),
//                                 const SizedBox(width: 6),
//                                 // On/Off Badge
//                                 Container(
//                                   padding: const EdgeInsets.symmetric(
//                                       horizontal: 6, vertical: 2),
//                                   decoration: BoxDecoration(
//                                     color: widget.isOnCommand
//                                         ? Colors.greenAccent.withOpacity(0.2)
//                                         : Colors.redAccent.withOpacity(0.2),
//                                     borderRadius: BorderRadius.circular(8),
//                                   ),
//                                   child: Text(
//                                     widget.isOnCommand ? 'ON' : 'OFF',
//                                     style: TextStyle(
//                                       color: widget.isOnCommand
//                                           ? Colors.greenAccent
//                                           : Colors.redAccent,
//                                       fontSize: 9,
//                                       fontWeight: FontWeight.bold,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               widget.userText,
//                               style: TextStyle(
//                                 color: textColor,
//                                 fontSize: 14,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // Divider
//                   Container(
//                     height: 1,
//                     color: widget.commandColor.withOpacity(0.2),
//                   ),
//                   const SizedBox(height: 10),
//                   // Assistant response row
//                   Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // Assistant Icon
//                       Container(
//                         padding: const EdgeInsets.all(6),
//                         decoration: BoxDecoration(
//                           color: Colors.greenAccent.withOpacity(0.15),
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                         child: const Icon(
//                           Icons.assistant,
//                           color: Colors.greenAccent,
//                           size: 18,
//                         ),
//                       ),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "Assistant",
//                               style: TextStyle(
//                                 color: Colors.greenAccent,
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 12,
//                               ),
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               widget.assistantText,
//                               style: TextStyle(
//                                 color: textColor.withOpacity(0.85),
//                                 fontSize: 14,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ============================================================================
// // ANIMATED COMMAND ICON
// // ============================================================================
// class _AnimatedCommandIcon extends StatefulWidget {
//   final IconData icon;
//   final Color color;
//   final bool isOn;
//
//   const _AnimatedCommandIcon({
//     required this.icon,
//     required this.color,
//     required this.isOn,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   State<_AnimatedCommandIcon> createState() => _AnimatedCommandIconState();
// }
//
// class _AnimatedCommandIconState extends State<_AnimatedCommandIcon>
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
//
//     if (widget.isOn) {
//       _controller.repeat(reverse: true);
//     }
//   }
//
//   @override
//   void didUpdateWidget(covariant _AnimatedCommandIcon oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.isOn != oldWidget.isOn) {
//       if (widget.isOn) {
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
//         final glowIntensity = widget.isOn ? _controller.value : 0.0;
//         final scale = widget.isOn ? (0.95 + glowIntensity * 0.1) : 1.0;
//
//         return Transform.scale(
//           scale: scale,
//           child: Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: widget.color.withOpacity(0.15 + glowIntensity * 0.1),
//               borderRadius: BorderRadius.circular(10),
//               boxShadow: widget.isOn
//                   ? [
//                 BoxShadow(
//                   color: widget.color.withOpacity(0.3 + glowIntensity * 0.3),
//                   blurRadius: 8 + glowIntensity * 8,
//                   spreadRadius: 1 + glowIntensity * 2,
//                 ),
//               ]
//                   : [],
//               border: Border.all(
//                 color: widget.color.withOpacity(widget.isOn ? 0.5 : 0.2),
//                 width: widget.isOn ? 1.5 : 1,
//               ),
//             ),
//             child: Icon(
//               widget.icon,
//               color: widget.color,
//               size: 20,
//             ),
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ============================================================================
// // ANIMATED SPEAKER ICON
// // ============================================================================
// class _AnimatedSpeakerIcon extends StatefulWidget {
//   const _AnimatedSpeakerIcon({Key? key}) : super(key: key);
//
//   @override
//   State<_AnimatedSpeakerIcon> createState() => _AnimatedSpeakerIconState();
// }
//
// class _AnimatedSpeakerIconState extends State<_AnimatedSpeakerIcon>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//
//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 600),
//     )..repeat(reverse: true);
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
//         final scale = 0.9 + (_controller.value * 0.2);
//
//         return Transform.scale(
//           scale: scale,
//           child: Container(
//             padding: const EdgeInsets.all(6),
//             decoration: BoxDecoration(
//               color: Colors.greenAccent.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(8),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.greenAccent.withOpacity(0.3 + _controller.value * 0.2),
//                   blurRadius: 8 + _controller.value * 6,
//                   spreadRadius: 1,
//                 ),
//               ],
//             ),
//             child: const Icon(
//               Icons.volume_up,
//               color: Colors.greenAccent,
//               size: 18,
//             ),
//           ),
//         );
//       },
//     );
//   }
// }



import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:smart_seat_solutions/sharedFiles/bluetooth_scanner/ble_fallback_screen.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:string_similarity/string_similarity.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_seat_solutions/sharedFiles/mqtt_connection_service.dart';

class VoiceAssistantScreen extends StatefulWidget {
  final bool isDark;
  final MQTTService mqttService;
  final bool mqttConnected;

  // Climate control states
  final bool heater1Active;
  final bool heater2Active;
  final bool fanOn;

  // Lumbar control states
  final bool lumbarCompressorActive;
  final bool valve1Active;
  final bool valve2Active;

  // Climate control callbacks
  final Function(bool) onHeater1Toggle;
  final Function(bool) onHeater2Toggle;
  final Function(bool) onFanToggle;

  // Lumbar control callbacks
  final Function(bool) onLumbarCompressorToggle;
  final Function(bool) onValve1Toggle;
  final Function(bool) onValve2Toggle;

  // NEW: Lumbar level notifier
  final ValueNotifier<int> lumbarLevelNotifier;
  final BLEService bluetoothService;

  const VoiceAssistantScreen({
    Key? key,
    required this.isDark,
    required this.mqttService,
    required this.mqttConnected,
    required this.onHeater1Toggle,
    required this.onHeater2Toggle,
    required this.onFanToggle,
    required this.heater1Active,
    required this.heater2Active,
    required this.fanOn,
    required this.lumbarCompressorActive,
    required this.valve1Active,
    required this.valve2Active,
    required this.onLumbarCompressorToggle,
    required this.onValve1Toggle,
    required this.onValve2Toggle,
    required this.lumbarLevelNotifier,
    required this.bluetoothService,
  }) : super(key: key);

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen>
    with TickerProviderStateMixin {
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;
  final LanguageIdentifier _languageIdentifier =
  LanguageIdentifier(confidenceThreshold: 0.5);

  bool _isAssistantActive = false;
  bool _isListening = false;
  bool _speechAvailable = false;

  String _recognizedText = '';
  String _replyText = '';
  String _detectedLanguage = 'en';
  List<Map<String, String>> _chatHistory = [];

  // NEW: History visibility state - hidden by default
  bool _isHistoryVisible = false;

  // Animation controllers
  late AnimationController _micPulseController;
  late AnimationController _statusCardsController;
  late Animation<double> _micPulseAnimation;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
    _initializeAll();

    // Initialize animation controllers
    _micPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _micPulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _micPulseController, curve: Curves.easeInOut),
    );

    _statusCardsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  Future<void> _initializeAll() async {
    await _initPermissions();
    await _initializeSpeech();
    _setupTtsHandlers();
  }

  Future<void> _initPermissions() async {
    await [
      Permission.microphone,
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
  }

  Future<void> _initializeSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: _onSpeechStatus,
      onError: _onSpeechError,
    );
    setState(() {});
  }

  void _onSpeechStatus(String status) {
    debugPrint('Speech status: $status');
    if (status == "listening") {
      setState(() {
        _isListening = true;
        _isAssistantActive = true;
      });
      _micPulseController.repeat(reverse: true);
    } else if (status == "done" || status == "notListening") {
      setState(() {
        _isListening = false;
        _isAssistantActive = false;
      });
      _micPulseController.stop();
      _micPulseController.reset();
    }
  }

  void _onSpeechError(dynamic error) {
    debugPrint('Speech error: ${error.errorMsg ?? error.toString()}');
    setState(() {
      _isListening = false;
      _isAssistantActive = false;
    });
    _micPulseController.stop();
    _micPulseController.reset();
  }

  void _setupTtsHandlers() {
    _flutterTts.setStartHandler(() {
      setState(() => _isListening = false);
    });
    _flutterTts.setCompletionHandler(() {
      setState(() => _isListening = false);
    });
    _flutterTts.setErrorHandler((err) {
      debugPrint("TTS Error: $err");
      setState(() => _isListening = false);
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    _micPulseController.dispose();
    _statusCardsController.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    if (!_speechAvailable) {
      _speechAvailable = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
      if (!_speechAvailable) {
        setState(() => _replyText = "Speech recognition not available");
        return;
      }
    }

    await _flutterTts.stop();

    setState(() {
      _isListening = true;
      _recognizedText = '';
      _replyText = '';
      _isAssistantActive = true;
    });

    _micPulseController.repeat(reverse: true);

    String locale = _detectedLanguage.startsWith('hi') ? 'hi_IN' : 'en_US';

    debugPrint("🎧 Listening...");
    await _speech.listen(
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 20),
      localeId: locale,
      partialResults: true,
      onResult: (result) async {
        if (!mounted) return;
        setState(() => _recognizedText = result.recognizedWords);
        debugPrint("📢 Heard: ${result.recognizedWords}");
        if (result.finalResult && _recognizedText.isNotEmpty) {
          final lang = await _detectLanguage(_recognizedText);
          setState(() => _detectedLanguage = lang);
          await _processCommand(_recognizedText, lang);
          setState(() {
            _isListening = false;
            _isAssistantActive = false;
          });
          _micPulseController.stop();
          _micPulseController.reset();
        }
      },
    );
  }

  Future<String> _detectLanguage(String text) async {
    try {
      final language = await _languageIdentifier.identifyLanguage(text);
      debugPrint("Detected Language: $language");
      return language;
    } catch (e) {
      debugPrint("Language detection failed: $e");
      return 'en';
    }
  }

  Future<void> _assistantSay(String text) async {
    await _speech.stop();
    setState(() {
      _replyText = text;
      if (_recognizedText.isNotEmpty) {
        _chatHistory.add({'user': _recognizedText, 'assistant': text});
      }
    });
    final ttsLang = _detectedLanguage.startsWith('hi') ? 'hi-IN' : 'en-US';
    await _flutterTts.setLanguage(ttsLang);
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.speak(text);
  }

  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final int? userId = prefs.getInt('userId') ?? 0;
    return userId;
  }

  // Future<void> publishJsonMessage(String topic, bool value) async {
  //   if (!widget.mqttConnected) return;
  //
  //   final userId = await getUserId();
  //   final message = jsonEncode({
  //     "userId": userId,
  //     "value": value ? 1 : 0,
  //     "timestamp": DateTime.now().toIso8601String(),
  //     "VoiceAssistant": true
  //   });
  //   await widget.mqttService.publishMessage(topic, message);
  // }
  //
  // Future<void> _publishLumbarAdjustment(int level) async {
  //   if (!widget.mqttConnected) return;
  //
  //   final userId = await getUserId();
  //   final message = jsonEncode({
  //     "userId": userId,
  //     "value": level,
  //     "timestamp": DateTime.now().toIso8601String(),
  //     "VoiceAssistant": true
  //   });
  //   await widget.mqttService.publishMessage(
  //     'seat/lumbar/compressor2/adjustment',
  //     message,
  //   );
  // }

  Future<void> publishJsonMessage(String topic, bool value) async {
    final userId = await getUserId();

    if (widget.mqttConnected) {
      // MQTT path
      final message = jsonEncode({
        "userId": userId,
        "value": value ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
        "VoiceAssistant": true,
      });
      await widget.mqttService.publishMessage(topic, message);
      debugPrint("📡 MQTT published: $topic = $value");
    } else if (widget.bluetoothService.connectionState ==
        BluetoothConnectionState.connected) {
      // BLE fallback path
      final message = jsonEncode({
        "userId": userId,
        "topic": topic, // ✅ Include topic in BLE payload
        "value": value ? 1 : 0,
        "timestamp": DateTime.now().toIso8601String(),
        "VoiceAssistant": true,
      });
      await widget.bluetoothService.sendData(message);
      debugPrint("🔵 BLE published: $topic = $value");
    } else {
      debugPrint("⚠️ No connection available. Command dropped: $topic = $value");
    }
  }

  // ✅ UPDATED: Lumbar adjustment with BLE fallback
  Future<void> _publishLumbarAdjustment(int level) async {
    final userId = await getUserId();
    const topic = 'seat/lumbar/compressor2/adjustment';

    if (widget.mqttConnected) {
      // MQTT path
      final message = jsonEncode({
        "userId": userId,
        "value": level,
        "timestamp": DateTime.now().toIso8601String(),
        "VoiceAssistant": true,
      });
      await widget.mqttService.publishMessage(topic, message);
      debugPrint("📡 MQTT published lumbar adjustment: level=$level");
    } else if (widget.bluetoothService.connectionState ==
        BluetoothConnectionState.connected) {
      // BLE fallback path
      final message = jsonEncode({
        "userId": userId,
        "topic": topic, // ✅ Include topic in BLE payload
        "value": level,
        "timestamp": DateTime.now().toIso8601String(),
        "VoiceAssistant": true,
      });
      await widget.bluetoothService.sendData(message);
      debugPrint("🔵 BLE published lumbar adjustment: level=$level");
    } else {
      debugPrint("⚠️ No connection available. Lumbar adjustment dropped: level=$level");
    }
  }

  String? _extractCommand(String input, Map<String, List<String>> commands,
      {double threshold = 0.65}) {
    input = input.toLowerCase();
    String? bestKey;
    double bestScore = threshold;
    for (var entry in commands.entries) {
      for (String variant in entry.value) {
        final phrase = variant.toLowerCase();
        if (input.contains(phrase)) {
          return entry.key;
        }
        double score = StringSimilarity.compareTwoStrings(input, phrase);
        if (score > bestScore) {
          bestScore = score;
          bestKey = entry.key;
        }
        for (int i = 0; i <= input.length - phrase.length; i++) {
          final sub = input.substring(i, i + phrase.length);
          double partialScore =
          StringSimilarity.compareTwoStrings(sub, phrase);
          if (partialScore > bestScore) {
            bestScore = partialScore;
            bestKey = entry.key;
          }
        }
      }
    }
    return bestKey;
  }

  Future<void> _processCommand(String text, String language) async {
    debugPrint("🧩 Processing command: $text");
    String reply = '';

    final commands = <String, List<String>>{
      // Climate controls
      'fanOn': ['turn on fan', 'fan on', 'switch on fan', 'activate fan'],
      'fanOff': ['turn off fan', 'fan off', 'switch off fan', 'stop fan'],
      'heater1On': [
        'turn on heater one',
        'heater one on',
        'heater 1 on',
        'start heater one',
        'heater low on',
        'low heater on'
      ],
      'heater1Off': [
        'turn off heater one',
        'heater one off',
        'heater 1 off',
        'stop heater one',
        'heater low off',
        'low heater off'
      ],
      'heater2On': [
        'turn on heater two',
        'heater two on',
        'heater 2 on',
        'start heater two',
        'heater high on',
        'high heater on'
      ],
      'heater2Off': [
        'turn off heater two',
        'heater two off',
        'heater 2 off',
        'stop heater two',
        'heater high off',
        'high heater off'
      ],
      'lumbarOn': [
        'turn on lumbar',
        'lumbar on',
        'activate lumbar compressor',
        'start lumbar compressor',
        'lumbar start',
        'compressor on',
        'number one'
      ],
      'lumbarOff': [
        'turn off lumbar',
        'lumbar off',
        'deactivate lumbar compressor',
        'stop lumbar compressor',
        'lumbar stop',
        'compressor off'
      ],
      'valve1On': [
        'turn on valve one',
        'valve one on',
        'activate valve 1',
        'start valve 1',
        'vol 1 on',
        'vol one on',
        'lumbar release',
        'start vol 1'
      ],
      'valve1Off': [
        'turn off valve one',
        'valve one off',
        'deactivate valve 1',
        'stop valve 1',
        'vol 1 of',
        'vol one off',
        'stop vol 1'
      ],
      'valve2On': [
        'turn on valve two',
        'valve two on',
        'activate valve 2',
        'start valve 2',
        'lumbar valve on',
        'vol 2 on',
        'start vol 2',
      ],
      'valve2Off': [
        'turn off valve two',
        'valve two off',
        'deactivate valve 2',
        'stop valve 2',
        'vol 2 of',
        'vol 2 off',
        'stop vol 2'
      ],
      'lumbarSet0': [
        'lumbar set level 0',
        'set 0',
        'lumbar set level zero',
        'set level zero',
        'lumbar level zero',
        'set level 0',
        'set zero'
      ],
      'lumbarSet1': [
        'lumbar set level 1',
        'set 1',
        'lumbar set level one',
        'lumbar set level on',
        'set level one',
        'lumbar level one',
        'set level 1',
        'set one'
      ],
      'lumbarSet2': [
        'lumbar set level 2',
        'set 2',
        'lumbar set level two',
        'lumbar set level to',
        'lumbar set level too',
        'set level two',
        'lumbar level two',
        'set level 2',
        'set two',
        'set to'
      ],
      'lumbarSet3': [
        'lumbar set level 3',
        'set 3',
        'lumbar set level three',
        'set level three',
        'lumbar level three',
        'set level 3',
        'set three'
      ],
      'lumbarSet4': [
        'lumbar set level 4',
        'set 4',
        'lumbar set level four',
        'set level four',
        'lumbar level four',
        'set level 4',
        'set four'
      ],
      'lumbarSet5': [
        'lumbar set level 5',
        'set 5',
        'lumbar set level five',
        'set level five',
        'lumbar level five',
        'set level 5',
        'set five'
      ],
    };

    String? result = _extractCommand(text, commands);

    switch (result) {
      case 'fanOn':
        if (widget.fanOn) {
          reply = language.startsWith('hi')
              ? "फैन पहले से चालू है।"
              : "Fan is already on.";
        } else {
          await publishJsonMessage('seat/fan', true);
          widget.onFanToggle(true);
          reply = language.startsWith('hi')
              ? "फैन चालू हो गया है।"
              : "Fan turned on.";
        }
        break;
      case 'fanOff':
        if (!widget.fanOn) {
          reply = language.startsWith('hi')
              ? "फैन पहले ही बंद है।"
              : "Fan is already off.";
        } else {
          await publishJsonMessage('seat/fan', false);
          widget.onFanToggle(false);
          reply = language.startsWith('hi')
              ? "फैन बंद हो गया है।"
              : "Fan turned off.";
        }
        break;
      case 'heater1On':
        if (widget.heater1Active) {
          reply = language.startsWith('hi')
              ? "हीटर 1 पहले से चालू है।"
              : "Heater 1 is already on.";
        } else {
          await publishJsonMessage('seat/heater1', true);
          widget.onHeater1Toggle(true);
          reply = language.startsWith('hi')
              ? "हीटर 1 चालू हो गया है।"
              : "Heater 1 turned on.";
        }
        break;
      case 'heater1Off':
        if (!widget.heater1Active) {
          reply = language.startsWith('hi')
              ? "हीटर 1 पहले ही बंद है।"
              : "Heater 1 is already off.";
        } else {
          await publishJsonMessage('seat/heater1', false);
          widget.onHeater1Toggle(false);
          reply = language.startsWith('hi')
              ? "हीटर 1 बंद हो गया है।"
              : "Heater 1 turned off.";
        }
        break;
      case 'heater2On':
        if (widget.heater2Active) {
          reply = language.startsWith('hi')
              ? "हीटर 2 पहले से चालू है।"
              : "Heater 2 is already on.";
        } else {
          await publishJsonMessage('seat/heater2', true);
          widget.onHeater2Toggle(true);
          reply = language.startsWith('hi')
              ? "हीटर 2 चालू हो गया है।"
              : "Heater 2 turned on.";
        }
        break;
      case 'heater2Off':
        if (!widget.heater2Active) {
          reply = language.startsWith('hi')
              ? "हीटर 2 पहले ही बंद है।"
              : "Heater 2 is already off.";
        } else {
          await publishJsonMessage('seat/heater2', false);
          widget.onHeater2Toggle(false);
          reply = language.startsWith('hi')
              ? "हीटर 2 बंद हो गया है।"
              : "Heater 2 turned off.";
        }
        break;
      case 'lumbarOn':
        if (widget.valve1Active || widget.valve2Active) {
          reply = language.startsWith('hi')
              ? "पहले वाल्व बंद करें।"
              : "Please turn off valves first.";
        } else if (widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "लंबर पहले से चालू है।"
              : "Lumbar compressor is already on.";
        } else {
          await publishJsonMessage('seat/lumbar/compressor2', true);
          widget.onLumbarCompressorToggle(true);
          reply = language.startsWith('hi')
              ? "लंबर चालू हो गया है।"
              : "Lumbar compressor turned on.";
        }
        break;
      case 'lumbarOff':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "लंबर पहले ही बंद है।"
              : "Lumbar compressor is already off.";
        } else {
          await publishJsonMessage('seat/lumbar/compressor2', false);
          widget.onLumbarCompressorToggle(false);
          reply = language.startsWith('hi')
              ? "लंबर बंद हो गया है।"
              : "Lumbar compressor turned off.";
        }
        break;
      case 'valve1On':
        if (widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर बंद करें।"
              : "Please turn off lumbar first.";
        } else if (widget.valve1Active) {
          reply = language.startsWith('hi')
              ? "वाल्व 1 पहले से चालू है।"
              : "Valve 1 is already on.";
        } else {
          await publishJsonMessage('seat/lumbar/valve2', true);
          widget.onValve1Toggle(true);
          reply = language.startsWith('hi')
              ? "वाल्व 1 चालू हो गया है।"
              : "Valve 1 turned on.";
        }
        break;
      case 'valve1Off':
        if (!widget.valve1Active) {
          reply = language.startsWith('hi')
              ? "वाल्व 1 पहले ही बंद है।"
              : "Valve 1 is already off.";
        } else {
          await publishJsonMessage('seat/lumbar/valve2', false);
          widget.onValve1Toggle(false);
          reply = language.startsWith('hi')
              ? "वाल्व 1 बंद हो गया है।"
              : "Valve 1 turned off.";
        }
        break;
      case 'valve2On':
        if (widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर बंद करें।"
              : "Please turn off lumbar first.";
        } else if (widget.valve2Active) {
          reply = language.startsWith('hi')
              ? "वाल्व 2 पहले से चालू है।"
              : "Valve 2 is already on.";
        } else {
          await publishJsonMessage('seat/lumbar/valve3', true);
          widget.onValve2Toggle(true);
          reply = language.startsWith('hi')
              ? "वाल्व 2 चालू हो गया है।"
              : "Valve 2 turned on.";
        }
        break;
      case 'valve2Off':
        if (!widget.valve2Active) {
          reply = language.startsWith('hi')
              ? "वाल्व 2 पहले ही बंद है।"
              : "Valve 2 is already off.";
        } else {
          await publishJsonMessage('seat/lumbar/valve3', false);
          widget.onValve2Toggle(false);
          reply = language.startsWith('hi')
              ? "वाल्व 2 बंद हो गया है।"
              : "Valve 2 turned off.";
        }
        break;
      case 'lumbarSet0':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "लंबर पहले से बंद है।"
              : "Lumbar is already off.";
          await publishJsonMessage('seat/lumbar/compressor2', false);
          widget.onLumbarCompressorToggle(false);
        } else {
          widget.lumbarLevelNotifier.value = 0;
          await _publishLumbarAdjustment(0);
          reply = language.startsWith('hi')
              ? "लंबर लेवल 0 पर सेट हो गया है।"
              : "Lumbar level set to 0.";
        }
        break;
      case 'lumbarSet1':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर चालू करें।"
              : "First please turn on the lumbar.";
        } else {
          widget.lumbarLevelNotifier.value = 1;
          await _publishLumbarAdjustment(1);
          reply = language.startsWith('hi')
              ? "लंबर लेवल 1 पर सेट हो गया है।"
              : "Lumbar level set to 1.";
        }
        break;
      case 'lumbarSet2':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर चालू करें।"
              : "First please turn on the lumbar.";
        } else {
          widget.lumbarLevelNotifier.value = 2;
          await _publishLumbarAdjustment(2);
          reply = language.startsWith('hi')
              ? "लंबर लेवल 2 पर सेट हो गया है।"
              : "Lumbar level set to 2.";
        }
        break;
      case 'lumbarSet3':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर चालू करें।"
              : "First please turn on the lumbar.";
        } else {
          widget.lumbarLevelNotifier.value = 3;
          await _publishLumbarAdjustment(3);
          reply = language.startsWith('hi')
              ? "लंबर लेवल 3 पर सेट हो गया है।"
              : "Lumbar level set to 3.";
        }
        break;
      case 'lumbarSet4':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर चालू करें।"
              : "First please turn on the lumbar.";
        } else {
          widget.lumbarLevelNotifier.value = 4;
          await _publishLumbarAdjustment(4);
          reply = language.startsWith('hi')
              ? "लंबर लेवल 4 पर सेट हो गया है।"
              : "Lumbar level set to 4.";
        }
        break;
      case 'lumbarSet5':
        if (!widget.lumbarCompressorActive) {
          reply = language.startsWith('hi')
              ? "पहले लंबर चालू करें।"
              : "First please turn on the lumbar.";
        } else {
          widget.lumbarLevelNotifier.value = 5;
          await _publishLumbarAdjustment(5);
          reply = language.startsWith('hi')
              ? "लंबर लेवल 5 पर सेट हो गया है।"
              : "Lumbar level set to 5.";
        }
        break;
      default:
        reply = language.startsWith('hi')
            ? "माफ़ कीजिए, मैं यह कमांड नहीं समझ पाया।"
            : "Sorry, I didn't understand.";
        break;
    }

    await _assistantSay(reply);

    setState(() {
      _isListening = false;
      _isAssistantActive = false;
    });
  }

  // Helper to get command icon
  IconData _getCommandIcon(String command) {
    command = command.toLowerCase();
    if (command.contains('fan')) return Icons.air;
    if (command.contains('heater')) return Icons.local_fire_department;
    if (command.contains('lumbar') || command.contains('compressor'))
      return Icons.chair_alt_outlined;
    if (command.contains('valve') || command.contains('vol'))
      return Icons.toggle_on_outlined;
    if (command.contains('level') || command.contains('set')) return Icons.tune;
    return Icons.mic;
  }

  // Helper to get command color
  Color _getCommandColor(String command) {
    command = command.toLowerCase();
    if (command.contains('fan')) return Colors.blueAccent;
    if (command.contains('heater')) return Colors.orangeAccent;
    if (command.contains('lumbar') || command.contains('compressor'))
      return Colors.purpleAccent;
    if (command.contains('valve') || command.contains('vol'))
      return Colors.tealAccent;
    if (command.contains('level') || command.contains('set'))
      return Colors.greenAccent;
    return Colors.blueAccent;
  }

  // Helper to check if command is "on" type
  bool _isOnCommand(String text) {
    text = text.toLowerCase();
    return text.contains('on') ||
        text.contains('start') ||
        text.contains('activate') ||
        text.contains('turn on') ||
        text.contains('चालू');
  }

  // NEW: Build Status Cards Grid with bigger cards
  Widget _buildStatusCardsGrid() {
    return AnimatedBuilder(
      animation: _statusCardsController,
      builder: (context, child) {
        final glowIntensity = _statusCardsController.value;
        final textColor = widget.isDark ? Colors.white : Colors.black87;
        final cardBg =
        widget.isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section Header
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.dashboard_outlined,
                      color: widget.isDark ? Colors.white70 : Colors.black54,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Current Status',
                      style: TextStyle(
                        color: widget.isDark ? Colors.white70 : Colors.black54,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Row 1: Climate Controls
              Row(
                children: [
                  Expanded(
                    child: _AnimatedStatusCard(
                      icon: Icons.air,
                      label: 'Fan',
                      isActive: widget.fanOn,
                      activeColor: Colors.blueAccent,
                      isDark: widget.isDark,
                      glowIntensity: glowIntensity,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AnimatedStatusCard(
                      icon: Icons.local_fire_department,
                      label: 'Heater 1',
                      isActive: widget.heater1Active,
                      activeColor: Colors.orangeAccent,
                      isDark: widget.isDark,
                      glowIntensity: glowIntensity,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AnimatedStatusCard(
                      icon: Icons.local_fire_department,
                      label: 'Heater 2',
                      isActive: widget.heater2Active,
                      activeColor: Colors.deepOrangeAccent,
                      isDark: widget.isDark,
                      glowIntensity: glowIntensity,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Row 2: Lumbar Controls
              Row(
                children: [
                  Expanded(
                    child: _AnimatedStatusCard(
                      icon: Icons.chair_alt_outlined,
                      label: 'Lumbar',
                      isActive: widget.lumbarCompressorActive,
                      activeColor: Colors.purpleAccent,
                      isDark: widget.isDark,
                      glowIntensity: glowIntensity,
                      extraLabel: widget.lumbarCompressorActive
                          ? 'L${widget.lumbarLevelNotifier.value}'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AnimatedStatusCard(
                      icon: Icons.toggle_on_outlined,
                      label: 'Valve 1',
                      isActive: widget.valve1Active,
                      activeColor: Colors.tealAccent,
                      isDark: widget.isDark,
                      glowIntensity: glowIntensity,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AnimatedStatusCard(
                      icon: Icons.toggle_off_outlined,
                      label: 'Valve 2',
                      isActive: widget.valve2Active,
                      activeColor: Colors.cyanAccent,
                      isDark: widget.isDark,
                      glowIntensity: glowIntensity,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Animated Chat History Widget
  Widget _chatHistoryWidget(Color textColor) {
    if (_chatHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 48,
              color: textColor.withOpacity(0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No conversation yet',
              style: TextStyle(
                color: textColor.withOpacity(0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap the mic to start',
              style: TextStyle(
                color: textColor.withOpacity(0.3),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      reverse: true,
      itemCount: _chatHistory.length,
      itemBuilder: (context, idx) {
        final reversedIndex = _chatHistory.length - 1 - idx;
        final item = _chatHistory[reversedIndex];
        return _AnimatedChatBubble(
          userText: item['user'] ?? '',
          assistantText: item['assistant'] ?? '',
          isDark: widget.isDark,
          commandIcon: _getCommandIcon(item['user'] ?? ''),
          commandColor: _getCommandColor(item['user'] ?? ''),
          isOnCommand: _isOnCommand(item['user'] ?? ''),
          index: idx,
        );
      },
    );
  }

  // NEW: Toggle history visibility
  void _toggleHistoryVisibility() {
    setState(() {
      _isHistoryVisible = !_isHistoryVisible;
    });
  }

  // NEW: Clear history
  void _clearHistory() {
    setState(() {
      _chatHistory.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final cardBg =
    widget.isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;

    return Scaffold(
      backgroundColor: widget.isDark ? const Color(0xFF172F48) : Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Animated Microphone Button
                GestureDetector(
                  onTap: () async {
                    if (_isListening) {
                      await _speech.stop();
                      setState(() {
                        _isListening = false;
                        _isAssistantActive = false;
                      });
                      _micPulseController.stop();
                      _micPulseController.reset();
                    } else {
                      await _assistantSay(_detectedLanguage.startsWith('hi')
                          ? "मैं सुन रहा हूँ।"
                          : "I am listening.");
                      await _startListening();
                    }
                  },
                  child: AnimatedBuilder(
                    animation: _micPulseAnimation,
                    builder: (context, child) {
                      final scale =
                      _isListening ? _micPulseAnimation.value : 1.0;

                      return Transform.scale(
                        scale: scale,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: _isListening ? 110 : 85,
                          height: _isListening ? 110 : 85,
                          decoration: BoxDecoration(
                            gradient: _isAssistantActive
                                ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.greenAccent.shade400,
                                Colors.green.shade600,
                              ],
                            )
                                : LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.blueAccent.shade200,
                                Colors.blueAccent.shade700,
                              ],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _isListening
                                    ? Colors.greenAccent.withOpacity(0.6)
                                    : Colors.blueAccent.withOpacity(0.3),
                                blurRadius: _isListening ? 30 : 10,
                                spreadRadius: _isListening ? 8 : 2,
                              ),
                              if (_isListening)
                                BoxShadow(
                                  color: Colors.greenAccent.withOpacity(0.3),
                                  blurRadius: 50,
                                  spreadRadius: 15,
                                ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (_isListening) ...[
                                _buildRipple(1.3, 0.2),
                                _buildRipple(1.5, 0.1),
                              ],
                              Icon(
                                _isListening ? Icons.mic : Icons.mic_none,
                                color: Colors.white,
                                size: _isListening ? 50 : 38,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Status Text
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _isListening
                        ? (_detectedLanguage.startsWith('hi')
                        ? "सुन रहा हूँ..."
                        : "Listening...")
                        : (_detectedLanguage.startsWith('hi')
                        ? "माइक दबाएँ।"
                        : "Tap mic to start."),
                    key: ValueKey(_isListening),
                    style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 10),

                // Current Recognition Text
                if (_recognizedText.isNotEmpty)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.blueAccent.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.record_voice_over,
                          color: Colors.blueAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _recognizedText,
                            style: TextStyle(color: textColor, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_recognizedText.isNotEmpty) const SizedBox(height: 8),

                // Reply Text with Animation
                if (_replyText.isNotEmpty)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.greenAccent.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        _AnimatedSpeakerIcon(),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _replyText,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 12),

                // Status Cards Grid - Bigger Cards
                _buildStatusCardsGrid(),

                const SizedBox(height: 8),

                // History Section Header with Show/Hide Toggle
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history,
                        color: textColor.withOpacity(0.6),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Conversation History',
                        style: TextStyle(
                          color: textColor.withOpacity(0.6),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_chatHistory.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_chatHistory.length}',
                            style: const TextStyle(
                              color: Colors.blueAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      // Clear History Button
                      if (_chatHistory.isNotEmpty && _isHistoryVisible)
                        GestureDetector(
                          onTap: _clearHistory,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                              size: 18,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      // Show/Hide Toggle Button
                      GestureDetector(
                        onTap: _toggleHistoryVisibility,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _isHistoryVisible
                                ? Colors.blueAccent.withOpacity(0.2)
                                : cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _isHistoryVisible
                                  ? Colors.blueAccent.withOpacity(0.5)
                                  : Colors.grey.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedRotation(
                                turns: _isHistoryVisible ? 0.5 : 0,
                                duration: const Duration(milliseconds: 300),
                                child: Icon(
                                  Icons.keyboard_arrow_down,
                                  color: _isHistoryVisible
                                      ? Colors.blueAccent
                                      : textColor.withOpacity(0.6),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isHistoryVisible ? 'Hide' : 'Show',
                                style: TextStyle(
                                  color: _isHistoryVisible
                                      ? Colors.blueAccent
                                      : textColor.withOpacity(0.6),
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

                // Animated History Container
                AnimatedCrossFade(
                  firstChild: const SizedBox(height: 0),
                  secondChild: Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.35,
                    ),
                    child: _chatHistoryWidget(textColor),
                  ),
                  crossFadeState: _isHistoryVisible
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 300),
                ),

                // Collapsed History Preview
                if (!_isHistoryVisible && _chatHistory.isNotEmpty)
                  GestureDetector(
                    onTap: _toggleHistoryVisibility,
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blueAccent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.chat_bubble_outline,
                              color: Colors.blueAccent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Last command:',
                                  style: TextStyle(
                                    color: textColor.withOpacity(0.5),
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _chatHistory.last['user'] ?? '',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: textColor.withOpacity(0.4),
                            size: 20,
                          ),
                        ],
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

  // Build ripple effect widget
  Widget _buildRipple(double scale, double opacity) {
    return AnimatedBuilder(
      animation: _micPulseController,
      builder: (context, child) {
        final animScale = 1.0 + (_micPulseController.value * (scale - 1.0));
        final animOpacity = opacity * (1.0 - _micPulseController.value);

        return Transform.scale(
          scale: animScale,
          child: Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.greenAccent.withOpacity(animOpacity),
                width: 3,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED STATUS CARD (Bigger version)
// ============================================================================
class _AnimatedStatusCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final bool isDark;
  final double glowIntensity;
  final String? extraLabel;

  const _AnimatedStatusCard({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.isDark,
    required this.glowIntensity,
    this.extraLabel,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedStatusCard> createState() => _AnimatedStatusCardState();
}

class _AnimatedStatusCardState extends State<_AnimatedStatusCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconController;

  @override
  void initState() {
    super.initState();
    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.isActive) {
      _iconController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _iconController.repeat(reverse: true);
      } else {
        _iconController.stop();
        _iconController.reset();
      }
    }
  }

  @override
  void dispose() {
    _iconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
    widget.isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;

    return AnimatedBuilder(
      animation: _iconController,
      builder: (context, child) {
        final iconGlow = widget.isActive ? _iconController.value : 0.0;
        final iconScale = widget.isActive ? (0.9 + iconGlow * 0.2) : 1.0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: widget.isActive
                ? widget.activeColor.withOpacity(0.15)
                : cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isActive
                  ? widget.activeColor
                  .withOpacity(0.5 + widget.glowIntensity * 0.3)
                  : Colors.grey.withOpacity(0.2),
              width: widget.isActive ? 2 : 1,
            ),
            boxShadow: widget.isActive
                ? [
              BoxShadow(
                color: widget.activeColor
                    .withOpacity(0.2 + widget.glowIntensity * 0.2),
                blurRadius: 12 + widget.glowIntensity * 8,
                spreadRadius: 2 + widget.glowIntensity * 2,
              ),
            ]
                : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated Icon Container
              Transform.scale(
                scale: iconScale,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.isActive
                        ? widget.activeColor.withOpacity(0.2 + iconGlow * 0.1)
                        : Colors.grey.withOpacity(0.1),
                    shape: BoxShape.circle,
                    boxShadow: widget.isActive
                        ? [
                      BoxShadow(
                        color: widget.activeColor
                            .withOpacity(0.3 + iconGlow * 0.3),
                        blurRadius: 10 + iconGlow * 8,
                        spreadRadius: 2 + iconGlow * 2,
                      ),
                    ]
                        : [],
                  ),
                  child: Icon(
                    widget.icon,
                    size: 26,
                    color: widget.isActive
                        ? widget.activeColor
                        : (widget.isDark ? Colors.white38 : Colors.black38),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Label
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.isActive
                      ? widget.activeColor
                      : textColor.withOpacity(0.7),
                  fontSize: 12,
                  fontWeight:
                  widget.isActive ? FontWeight.w600 : FontWeight.normal,
                ),
                textAlign: TextAlign.center,
              ),
              // Extra Label (e.g., Level)
              if (widget.extraLabel != null) ...[
                const SizedBox(height: 2),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: widget.activeColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.extraLabel!,
                    style: TextStyle(
                      color: widget.activeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              // Status Indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.isActive
                          ? widget.activeColor
                          : Colors.grey.shade400,
                      boxShadow: widget.isActive
                          ? [
                        BoxShadow(
                          color: widget.activeColor.withOpacity(0.6),
                          blurRadius: 6,
                          spreadRadius: 2,
                        ),
                      ]
                          : [],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.isActive ? 'ON' : 'OFF',
                    style: TextStyle(
                      color: widget.isActive
                          ? widget.activeColor
                          : Colors.grey.shade500,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED CHAT BUBBLE
// ============================================================================
class _AnimatedChatBubble extends StatefulWidget {
  final String userText;
  final String assistantText;
  final bool isDark;
  final IconData commandIcon;
  final Color commandColor;
  final bool isOnCommand;
  final int index;

  const _AnimatedChatBubble({
    required this.userText,
    required this.assistantText,
    required this.isDark,
    required this.commandIcon,
    required this.commandColor,
    required this.isOnCommand,
    required this.index,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedChatBubble> createState() => _AnimatedChatBubbleState();
}

class _AnimatedChatBubbleState extends State<_AnimatedChatBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    Future.delayed(Duration(milliseconds: widget.index * 50), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
    widget.isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade50;
    final textColor = widget.isDark ? Colors.white : Colors.black87;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.commandColor.withOpacity(0.3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.commandColor.withOpacity(0.1),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User message row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AnimatedCommandIcon(
                        icon: widget.commandIcon,
                        color: widget.commandColor,
                        isOn: widget.isOnCommand,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  "You",
                                  style: TextStyle(
                                    color: widget.commandColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: widget.isOnCommand
                                        ? Colors.greenAccent.withOpacity(0.2)
                                        : Colors.redAccent.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    widget.isOnCommand ? 'ON' : 'OFF',
                                    style: TextStyle(
                                      color: widget.isOnCommand
                                          ? Colors.greenAccent
                                          : Colors.redAccent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.userText,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 1,
                    color: widget.commandColor.withOpacity(0.2),
                  ),
                  const SizedBox(height: 10),
                  // Assistant response row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.greenAccent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.assistant,
                          color: Colors.greenAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Assistant",
                              style: TextStyle(
                                color: Colors.greenAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.assistantText,
                              style: TextStyle(
                                color: textColor.withOpacity(0.85),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED COMMAND ICON
// ============================================================================
class _AnimatedCommandIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final bool isOn;

  const _AnimatedCommandIcon({
    required this.icon,
    required this.color,
    required this.isOn,
    Key? key,
  }) : super(key: key);

  @override
  State<_AnimatedCommandIcon> createState() => _AnimatedCommandIconState();
}

class _AnimatedCommandIconState extends State<_AnimatedCommandIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    if (widget.isOn) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedCommandIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOn != oldWidget.isOn) {
      if (widget.isOn) {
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
        final glowIntensity = widget.isOn ? _controller.value : 0.0;
        final scale = widget.isOn ? (0.95 + glowIntensity * 0.1) : 1.0;

        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.color.withOpacity(0.15 + glowIntensity * 0.1),
              borderRadius: BorderRadius.circular(10),
              boxShadow: widget.isOn
                  ? [
                BoxShadow(
                  color:
                  widget.color.withOpacity(0.3 + glowIntensity * 0.3),
                  blurRadius: 8 + glowIntensity * 8,
                  spreadRadius: 1 + glowIntensity * 2,
                ),
              ]
                  : [],
              border: Border.all(
                color: widget.color.withOpacity(widget.isOn ? 0.5 : 0.2),
                width: widget.isOn ? 1.5 : 1,
              ),
            ),
            child: Icon(
              widget.icon,
              color: widget.color,
              size: 20,
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// ANIMATED SPEAKER ICON
// ============================================================================
class _AnimatedSpeakerIcon extends StatefulWidget {
  const _AnimatedSpeakerIcon({Key? key}) : super(key: key);

  @override
  State<_AnimatedSpeakerIcon> createState() => _AnimatedSpeakerIconState();
}

class _AnimatedSpeakerIconState extends State<_AnimatedSpeakerIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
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
        final scale = 0.9 + (_controller.value * 0.2);

        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color:
                  Colors.greenAccent.withOpacity(0.3 + _controller.value * 0.2),
                  blurRadius: 8 + _controller.value * 6,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.volume_up,
              color: Colors.greenAccent,
              size: 16,
            ),
          ),
        );
      },
    );
  }
}