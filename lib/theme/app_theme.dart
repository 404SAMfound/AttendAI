import 'package:flutter/material.dart';

class AppTheme {
  // Background & Surface
  static const Color creamBg = Color(0xFFEFF7F5);
  static const Color warmSurface = Color(0xFFEAF3F3);
  static const Color itemBg = Color(0xFFE8F0EE);

  // Primary Navy
  static const Color chocolate = Color(0xFF1B2A4A);
  static const Color warmBrown = Color(0xFF243A60);

  // Status Colors
  static const Color olive = Color(0xFF2F9E63);
  static const Color dustyPink = Color(0xFFE2574C);
  static const Color golden = Color(0xFFD99A3D);
  static const Color dustyRose = Color(0xFFE2574C);
  static const Color softOrange = Color(0xFFD99A3D);

  // Status Background Tints
  static const Color successBg = Color(0xFFE1F2E7);
  static const Color errorBg = Color(0xFFFBE6E4);
  static const Color warningBg = Color(0xFFFBEFD9);
  static const Color navyBg = Color(0xFFE3E8F0);

  // Text
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6660);
  static const Color textMuted = Color(0xFFB8A99A);

  // Glass / Card
  static const Color glassBg = Color(0xF2FEFCF8);
  static const Color glassBorder = Color(0x8090A8A0);
  static const Color cardShadow = Color(0xFFD6EAEA);

  // Background decorative
  static const Color decorTriangle = Color(0xFFB8D4D0);
  static const Color decorBlob = Color(0xFFD4ECE8);

  static const Color creamWhite = Color(0xFFFFFDF7);

  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: null,
  );
}
