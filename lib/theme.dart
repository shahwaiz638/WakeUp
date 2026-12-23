import 'package:flutter/material.dart';

/// Colours and the app theme: white background, candy pastels, chunky type.
class Cute {
  static const pink = Color(0xFFFF5FA2);
  static const ink = Color(0xFF2B2140);
  static const soft = Color(0xFF8A7FA3);
  static const cloud = Color(0xFFF7F2FB);

  static const pastels = [
    Color(0xFFFFE0EE), // strawberry milk
    Color(0xFFE9E0FF), // lilac
    Color(0xFFDDF7EA), // mint
    Color(0xFFFFF3CC), // butter
    Color(0xFFDDEEFF), // sky
  ];

  static Color pastel(int i) => pastels[i % pastels.length];

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: pink,
      brightness: Brightness.light,
    ).copyWith(
      primary: pink,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: soft,
      surfaceTint: Colors.transparent,
      surfaceContainerHigh: cloud,
      surfaceContainerHighest: const Color(0xFFEFE7F7),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
    );
  }

  /// Heading style used at the top of screens and sections.
  static const title = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w900,
    color: ink,
    letterSpacing: -0.5,
  );

  static const section = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: ink,
  );
}

const puzzleEmoji = ['🧮', '🧠', '📳', '⌨️'];
const difficultyEmoji = ['🌱', '🔥', '💀'];
