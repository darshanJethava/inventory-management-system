/// Central app constants — spacing, sizing, colors.
library;

import 'package:flutter/material.dart';

// ─── Colors ───────────────────────────────────────────────────────────────────
const kPrimaryGreen = Color(0xFF2E7D32);
const kPrimaryGreenLight = Color(0xFF43A047);
const kPrimaryGreenDark = Color(0xFF1B5E20);
const kBgPage = Color(0xFFF4F6F8);
const kBgCard = Colors.white;
const kBorderColor = Color(0xFFE8EAF0);
const kTextPrimary = Color(0xFF1A1A2E);
const kTextSecondary = Color(0xFF6B7280);
const kTextHint = Color(0xFF9CA3AF);
const kSuccessGreen = Color(0xFF16A34A);
const kWarningOrange = Color(0xFFF59E0B);
const kErrorRed = Color(0xFFDC2626);
const kInfoBlue = Color(0xFF1E88E5);
const kPurple = Color(0xFF7C3AED);

// ─── Spacing ──────────────────────────────────────────────────────────────────
const kSpaceXS = 4.0;
const kSpaceSM = 8.0;
const kSpaceMD = 16.0;
const kSpaceLG = 24.0;
const kSpaceXL = 32.0;
const kSpaceXXL = 48.0;

// ─── Radius ───────────────────────────────────────────────────────────────────
const kRadiusSM = 8.0;
const kRadiusMD = 12.0;
const kRadiusLG = 16.0;
const kRadiusXL = 24.0;
const kRadiusCircle = 100.0;

// ─── Shadows ──────────────────────────────────────────────────────────────────
List<BoxShadow> get kCardShadow => [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ];

List<BoxShadow> get kElevatedShadow => [
      BoxShadow(
        color: kPrimaryGreen.withValues(alpha: 0.2),
        blurRadius: 20,
        offset: const Offset(0, 6),
      ),
    ];
