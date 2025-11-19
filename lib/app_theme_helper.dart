import 'package:flutter/material.dart';
import 'theme.dart';

/// App Theme Helper Class
class AppTheme {
  /// Primary color for the app
  static const Color primaryColor = LightModeColors.lightPrimary;
  
  /// Secondary color for the app
  static const Color secondaryColor = LightModeColors.lightSecondary;
  
  /// Error color for the app
  static const Color errorColor = LightModeColors.lightError;
  
  /// Get the current theme data
  static ThemeData get lightThemeData => lightTheme;
  static ThemeData get darkThemeData => darkTheme;
}