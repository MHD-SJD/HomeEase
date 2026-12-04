import 'package:flutter/material.dart';

class AppColors {
  // Exact 6 Hex Codes from Palette
  static const Color darkForest = Color(0xFF051F20);   // #051F20
  static const Color deepEvergreen = Color(0xFF0B2B26); // #0B2B26
  static const Color richForest = Color(0xFF163832);   // #163832
  static const Color primaryGreen = Color(0xFF235347); // #235347 (Main Primary Brand)
  static const Color softSage = Color(0xFF8EB69B);     // #8EB69B (Secondary Accent / Border)
  static const Color lightMint = Color(0xFFDAF1DE);    // #DAF1DE (Surface / Active Background)
  static const Color mutedText = Color(0xFF4B5563);    // Secondary / Muted Text Color

  // Gradients
  static const LinearGradient welcomeGradient = LinearGradient(
    colors: [deepEvergreen, primaryGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [darkForest, richForest],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
