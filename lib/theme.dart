import 'package:flutter/material.dart';

/// のみわすれゼロ テーマ。落ち着いた緑（信頼・健康）＋やわらかい配色。
class AppTheme {
  static const Color seed = Color(0xFF1F8A70); // ティールグリーン
  static const Color accent = Color(0xFFF2A65A); // 残量少などの注意色（やわらかオレンジ）

  /// 薬カードに割り当てる選択肢の色。
  static const List<int> palette = [
    0xFF1F8A70, // green
    0xFF3B82C4, // blue
    0xFFB5577A, // rose
    0xFF7B6CC4, // purple
    0xFFC78B3B, // amber
    0xFF4FA3A3, // teal
    0xFFD4654F, // terracotta
    0xFF5C7A4F, // olive
  ];

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF1B3B33),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD9E2DE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD9E2DE)),
        ),
      ),
    );
  }
}
