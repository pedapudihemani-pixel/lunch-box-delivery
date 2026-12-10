import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Lunch Box Vizag Partner — Midnight Navy (#22244A) & Crisp White Theme
  static const Color primary = Color(0xFF22244A); // Midnight Navy
  static const Color primaryDark = Color(0xFF161834);
  static const Color primarySoft = Color(0xFFECEEF6);

  static const Color teal = Color(0xFF33376B); // Slate Navy Accent
  static const Color tealSoft = Color(0xFFEFEFF8);

  // Warm Food & Alert Accents
  static const Color coral = Color(0xFFEF4444); // Crisp Drop Pin & Alert Red
  static const Color coralSoft = Color(0xFFFEECEC);

  static const Color accent = Color(0xFFF59E0B); // Warm Saffron Amber
  static const Color accentSoft = Color(0xFFFEF6E6);

  static const Color success = Color(0xFF157347); // Medium-Dark Emerald Green
  static const Color successSoft = Color(0xFFE7F4ED);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);

  // Crisp High-Contrast Neutrals
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E5F1);
  static const Color divider = Color(0xFFEEF0F7);

  static const Color textPrimary = Color(0xFF0F172A); // Deep Navy Charcoal
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF22244A).withValues(alpha: 0.07),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ];
}
