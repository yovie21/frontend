import 'package:flutter/material.dart';

class AppColors {
  // Warungku — forest green, warm cream, restrained brass.
  static const primary = Color(0xFF244B38);
  static const primaryDark = Color(0xFF173626);
  static const secondary = Color(0xFFB8964B);
  static const accent = Color(0xFF527A5D);

  // Warm, low-glare surfaces and quiet separators.
  static const background = Color(0xFFF5F3EC);
  static const surface = Color(0xFFFFFEFA);
  static const border = Color(0xFFE5E1D6);
  static const borderLight = Color(0xFFEEEAE0);
  static const borderDark = Color(0xFFC9C3B5);

  // Readable editorial text hierarchy.
  static const textPrimary = Color(0xFF242A25);
  static const textSecondary = Color(0xFF6D746C);
  static const textMuted = Color(0xFF92978F);

  // Status & Badges
  static const alertBg = Color(0xFFFFF0ED);
  static const alertFg = Color(0xFFB83A32);
  static const statusError = Color(0xFFB83A32);
  static const statusWarning = Color(0xFF9A681A);
  static const warnBg = Color(0xFFFFF6E4);
  static const warnFg = Color(0xFF8B611D);
  static const successBg = Color(0xFFEAF2E8);
  static const successFg = Color(0xFF315C45);
}

class AppConstants {
  static const String baseUrl = 'https://warungku-brown.vercel.app/api';
  static const String appName = 'Warungku';
}
