import 'package:flutter/material.dart';

class AppColors {
  // Unified HomeEase Brand Palette (matching Customer App)
  // #0B132B (Deep Midnight Navy), #1C2541 (Dark Slate Blue), #3A506B (Muted Steel Blue),
  // #5BC0DE (Bright Sky Cyan), #F4D6B0 (Warm Cream Peach), #D97706 (Rich Amber Orange),
  // #FFD35B (Soft Sunny Yellow)
  static const Color primaryNavy = Color(0xFF0B132B);
  static const Color slateBlue = Color(0xFF1C2541);
  static const Color steelBlue = Color(0xFF3A506B);
  static const Color skyCyan = Color(0xFF5BC0DE);
  static const Color warmPeach = Color(0xFFF4D6B0);
  static const Color amberOrange = Color(0xFFD97706);
  static const Color sunnyYellow = Color(0xFFFFD35B);
  static const Color surfaceBg = Color(0xFFF4F7FB);

  // Mapped Semantic Brand Tokens (keeps all pages seamlessly themed)
  static const Color darkForest = Color(0xFF0B132B);    // Deep Midnight Navy
  static const Color deepEvergreen = Color(0xFF0B132B); // Deep Midnight Navy
  static const Color richForest = Color(0xFF1C2541);    // Dark Slate Blue
  static const Color primaryGreen = Color(0xFF1C2541);  // Dark Slate Blue (Primary Brand)
  static const Color softSage = Color(0xFF3A506B);      // Muted Steel Blue
  static const Color lightMint = Color(0xFFEAF6FA);     // Soft Sky Cyan Tint (Surface)
  static const Color mutedText = Color(0xFF5C6F84);     // Cool Slate Subtext

  // Gradients
  static const LinearGradient welcomeGradient = LinearGradient(
    colors: [primaryNavy, slateBlue, steelBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [primaryNavy, slateBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [sunnyYellow, amberOrange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
