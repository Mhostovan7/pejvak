
import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData light(int seed) => dark(seed);

  static ThemeData dark(int seed) => _theme(
        Color(seed),
        Brightness.dark,
      );

  static ThemeData _theme(Color seed, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: 'FA',
      scaffoldBackgroundColor: const Color(0xFF090A0C),
      splashFactory: InkSparkle.splashFactory,

      navigationBarTheme: const NavigationBarThemeData(
        height: 72,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: Colors.transparent,
        backgroundColor: Color(0xFF101114),
      ),

      sliderTheme: SliderThemeData(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 5,
        ),
        overlayShape: const RoundSliderOverlayShape(
          overlayRadius: 15,
        ),
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.onSurface.withValues(alpha: .18),
        thumbColor: scheme.primary,
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: const Color(0xFF17181C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1A1B1F),
        border: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(16),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
