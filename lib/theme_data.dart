import 'package:flutter/material.dart';

ThemeData lightMode = ThemeData(
  brightness: Brightness.light,
  colorScheme: ColorScheme.light(
    surface: Colors.grey.shade300,
    primary: Colors.grey.shade100,
    secondary: Colors.black,
    onPrimary: Colors.black,
    onSurface: Colors.black,
  ),
  textTheme: const TextTheme(
    bodySmall: TextStyle(color: Colors.black),
    labelSmall: TextStyle(color: Colors.black),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: Colors.black,
    ),
  ),
  timePickerTheme: TimePickerThemeData(
    dayPeriodTextColor: Colors.black,
    dayPeriodColor: Colors.grey.shade500,
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.grey[200],
    indicatorColor: Colors.grey[400], // Soft grey for selected background
    labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (Set<WidgetState> states) {
        return TextStyle(
          color: states.contains(WidgetState.selected)
              ? Colors.black
              : Colors.grey[800],
          fontWeight: FontWeight.w500,
        );
      },
    ),
    iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (Set<WidgetState> states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Colors.black
              : Colors.grey[800],
        );
      },
    ),
  ),
);

ThemeData darkMode = ThemeData(
  brightness: Brightness.dark,
  colorScheme: ColorScheme.dark(
    surface: Colors.grey.shade900,
    primary: Colors.grey.shade800,
    secondary: Colors.white,
    onPrimary: Colors.white,
    onSurface: Colors.white,
  ),
  textTheme: const TextTheme(
    bodySmall: TextStyle(color: Colors.white),
    labelSmall: TextStyle(color: Colors.white),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: Colors.white,
    ),
  ),
  timePickerTheme: TimePickerThemeData(
    dayPeriodTextColor: Colors.white,
    dayPeriodColor: Colors.grey.shade500,
  ),
);

