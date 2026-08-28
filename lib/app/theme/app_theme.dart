import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Deep royal-blue used for the splash header and brand text.
  static const Color navy = Color(0xFF003893);

  /// Nepal flag crimson field.
  static const Color crimson = Color(0xFFDC143C);

  /// Nepal flag blue border.
  static const Color flagBorder = Color(0xFF003893);

  static const Color white = Color(0xFFFFFFFF);

  /// Primary text colour for labels and headings on light surfaces.
  static const Color textDark = Color(0xFF1A1A1A);

  /// Secondary / muted text such as helper lines and hints.
  static const Color textMuted = Color(0xFF6B7280);

  /// Default border colour for input fields and dividers.
  static const Color border = Color(0xFFD0D5DD);

  /// Darker grey border used to outline emphasised cards (e.g. citizen info).
  static const Color borderDark = Color(0xFF9CA3AF);

  /// Muted surface used for cards and secondary panels.
  static const Color surface = Color(0xFFEDEDED);

  /// App background behind cards (light grey).
  static const Color background = Color(0xFFF3F4F6);

  // --- Status colours ---------------------------------------------------

  /// Warning / pending accent (amber).
  static const Color warning = Color(0xFFE08A00);

  /// Success / approved accent (green).
  static const Color success = Color(0xFF15A24A);

  /// Danger / rejected / offline accent — reuses the flag crimson family.
  static const Color danger = Color(0xFFD92D43);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.navy),
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.white,
    );
  }
}
