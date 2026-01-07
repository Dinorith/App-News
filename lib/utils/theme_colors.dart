import 'package:flutter/material.dart';

class ThemeColors {
  // Primary colors
  static const Color primaryBlue = Color(0xFF0066FF);

  // Light theme colors
  static const Color lightBackground = Color(0xFFF9FAFB);
  static const Color lightCardBackground = Colors.white;
  static const Color lightText = Colors.black;
  static const Color lightSubtext = Colors.black87;
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightSurfaceOverlay = Color(0xFFF3F4F6);

  // Dark theme colors
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkCardBackground = Color(0xFF2C2C2C);
  static const Color darkText = Colors.white;
  static const Color darkSubtext = Color(0xFFB0B0B0);
  static const Color darkBorder = Color(0xFF404040);
  static const Color darkSurfaceOverlay = Color(0xFF1E1E1E);

  // Get colors based on brightness
  static Color backgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkBackground
        : lightBackground;
  }

  static Color cardBackground(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkCardBackground
        : lightCardBackground;
  }

  static Color textColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkText
        : lightText;
  }

  static Color subtextColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkSubtext
        : lightSubtext;
  }

  static Color borderColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkBorder
        : lightBorder;
  }

  static Color surfaceOverlay(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkSurfaceOverlay
        : lightSurfaceOverlay;
  }

  static bool isDarkMode(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }
}
