import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF176B63);
  static const secondary = Color(0xFFDDF2EB);
  static const accent = Color(0xFF48A88A);
  static const background = Color(0xFFF7F9F8);
  static const card = Color(0xFFFFFFFF);
  static const text = Color(0xFF202B2A);
  static const secondaryText = Color(0xFF84918E);

  static const darkBackground = Color(0xFF101817);
  static const darkSecondaryBackground = Color(0xFF182321);
  static const darkCard = Color(0xFF1D2B28);
  static const darkElevatedCard = Color(0xFF243530);
  static const darkSecondary = Color(0xFF243530);
  static const darkText = Color(0xFFF3F7F5);
  static const darkSecondaryText = Color(0xFFA7B7B0);
  static const darkBorder = Color(0xFF344640);
  static const darkDisabled = Color(0xFF64736D);
  static const primaryDark = Color(0xFF48A88A);
  static const softMint = Color(0xFF8ED8BD);
  static const border = Color(0xFFDDE5E2);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color primaryOf(BuildContext context) =>
      isDark(context) ? primaryDark : primary;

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
