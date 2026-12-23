import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF176B63);
  static const secondary = Color(0xFFDDF2EB);
  static const accent = Color(0xFF48A88A);
  static const background = Color(0xFFF7F9F8);
  static const card = Color(0xFFFFFFFF);
  static const text = Color(0xFF202B2A);
  static const secondaryText = Color(0xFF84918E);

  static const darkBackground = Color(0xFF121A19);
  static const darkCard = Color(0xFF1E2927);
  static const darkSecondary = Color(0xFF263D38);
  static const darkText = Color(0xFFEAF2EF);
  static const darkSecondaryText = Color(0xFFA6B6B2);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color primaryOf(BuildContext context) =>
      isDark(context) ? accent : primary;

  static Color secondaryOf(BuildContext context) =>
      isDark(context) ? darkSecondary : secondary;

  static Color backgroundOf(BuildContext context) =>
      isDark(context) ? darkBackground : background;

  static Color cardOf(BuildContext context) =>
      isDark(context) ? darkCard : card;

  static Color textOf(BuildContext context) =>
      isDark(context) ? darkText : text;

  static Color secondaryTextOf(BuildContext context) =>
      isDark(context) ? darkSecondaryText : secondaryText;
}
