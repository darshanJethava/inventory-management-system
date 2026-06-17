import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Brand ──────────────────────────────────────────────────
  static const Color primary      = Color(0xFF166534); // Deep forest green
  static const Color primaryLight = Color(0xFF22C55E); // Vivid green
  static const Color primaryDark  = Color(0xFF14532D); // Darker forest
  static const Color accent       = Color(0xFF16A34A); // Mid green

  // ── Backgrounds ────────────────────────────────────────────
  static const Color background   = Color(0xFFF8FAF8); // Barely-green white
  static const Color surface      = Color(0xFFFFFFFF);
  static const Color surfaceAlt   = Color(0xFFF1F5F1); // Subtle tinted surface

  // ── Text ───────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint      = Color(0xFF9CA3AF);

  // ── Semantic ───────────────────────────────────────────────
  static const Color error   = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);
  static const Color success = Color(0xFF16A34A);
  static const Color info    = Color(0xFF2563EB);

  // ── UI Chrome ──────────────────────────────────────────────
  static const Color border      = Color(0xFFE5E7EB);
  static const Color borderLight = Color(0xFFF3F4F6);
  static const Color divider     = Color(0xFFE5E7EB);

  // ── Elevation / Shadow ─────────────────────────────────────
  static const Color shadowSoft  = Color(0x0A000000); // 4% black
  static const Color shadowMedium= Color(0x14000000); // 8% black
  static const Color shadowCard  = Color(0x1A000000); // 10% black

  // ── Navigation ─────────────────────────────────────────────
  static const Color navBackground = Color(0xFFFFFFFF);
  static const Color navActive     = Color(0xFF166534);
  static const Color navInactive   = Color(0xFF9CA3AF);

  // ── Payment method badge colors ────────────────────────────
  static const Color paymentCash  = Color(0xFF16A34A);
  static const Color paymentCard  = Color(0xFF2563EB);
  static const Color paymentUpi   = Color(0xFF7C3AED);
  static const Color paymentOther = Color(0xFF6B7280);
}
