//
// import 'package:flutter/material.dart';
// import 'package:flutter/rendering.dart';
// import 'package:smart_seat_solutions/authentication/login_screen.dart';
// import 'package:smart_seat_solutions/sharedFiles/splash_screen.dart';
// import 'package:smart_seat_solutions/widgets/themes.dart';
//
// void main() {
//   runApp(const MyApp());
// }
//
// class MyApp extends StatefulWidget {
//   const MyApp({super.key});
//
//   @override
//   State<MyApp> createState() => _MyAppState();
// }
//
// class _MyAppState extends State<MyApp> {
//   ThemeMode _themeMode = ThemeMode.dark;
//
//   void toggleTheme() {
//     setState(() {
//       _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'SmartSeat Login UI',
//       debugShowCheckedModeBanner: false,
//       theme: lightTheme,
//       darkTheme: darkTheme,
//       themeMode: _themeMode,
//       home: MainWrapper(
//         themeMode: _themeMode,
//         onToggleTheme: toggleTheme,
//       ),
//     );
//   }
// }
//
// // New wrapper widget to handle theme properly
// class MainWrapper extends StatelessWidget {
//   final ThemeMode themeMode;
//   final VoidCallback onToggleTheme;
//
//   const MainWrapper({
//     super.key,
//     required this.themeMode,
//     required this.onToggleTheme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = themeMode == ThemeMode.dark;
//
//     return Scaffold(
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         decoration: BoxDecoration(
//           gradient: isDark
//               ? const LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [Color(0xFF0F1A2B), Color(0xFF0C2438)],
//           )
//               : LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [Colors.white, Color(0xFFE8F0FF)],
//           ),
//         ),
//         child: SafeArea(
//           child: SplashScreen(
//             themeMode: themeMode,
//             onToggleTheme: onToggleTheme,
//           ),
//         ),
//       ),
//     );
//   }
// }


import 'package:flutter/material.dart';
import 'package:smart_seat_solutions/sharedFiles/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartSeat Login UI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const SplashScreen(),
    );
  }
}


