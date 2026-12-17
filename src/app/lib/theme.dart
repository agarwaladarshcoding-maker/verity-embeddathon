import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warm dark brown with a terracotta accent.
class C {
  static const bg = Color(0xFF1F1D1A);
  static const surface = Color(0xFF2A2825);
  static const surface2 = Color(0xFF34312D);
  static Color get line => highContrast ? const Color(0xFF8A8278) : const Color(0xFF3F3B36);
  static const text = Color(0xFFF3EEE6);
  /// High-contrast mode lifts the grey text and borders. Set from Settings.
  static bool highContrast = false;
  static Color get muted => highContrast ? const Color(0xFFE4DDD2) : const Color(0xFF9F978B);
  static const accent = Color(0xFFD97757);
  static const accentDeep = Color(0xFF8E4A3A);
  static const green = Color(0xFF3F6B4A);
  static const greenText = Color(0xFFCFE3C9);
}

TextStyle serif(double size, {Color color = C.text, FontWeight? w}) =>
    GoogleFonts.newsreader(fontSize: size, color: color, fontWeight: w ?? FontWeight.w500, height: 1.15);

/// Body text in the selected language's script font.
TextStyle body(String font, double size,
    {Color color = C.text, FontWeight? w, double? h}) {
  final base = GoogleFonts.getFont(font,
      fontSize: size, color: color, fontWeight: w ?? FontWeight.w400, height: h ?? 1.3);
  return base;
}

ThemeData buildTheme() => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: C.bg,
      colorScheme: const ColorScheme.dark(primary: C.accent, surface: C.surface),
      splashFactory: InkRipple.splashFactory,
      useMaterial3: true,
    );
