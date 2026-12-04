import 'package:flutter/material.dart';

// Light Theme
final ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  scaffoldBackgroundColor: const Color(0xFFF3F4F6),
  colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blue).copyWith(
    background: const Color(0xFFF3F4F6),
  ),
  textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.black87)),
);

// Dark Theme
final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: const Color(0xFFF3F4F6), // screen background (same as light for mockup)
  colorScheme: const ColorScheme.dark().copyWith(
    background: Color(0xFF0B1521),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    border: InputBorder.none,
  ),
);
