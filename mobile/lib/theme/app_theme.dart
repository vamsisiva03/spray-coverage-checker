import 'package:material_ui/material_ui.dart';

/// High-contrast, sunlight-readable theme designed for outdoor field use.
class AppTheme {
  const AppTheme._();

  // Deep spray-droplet blue gives strong contrast on white in bright sunlight.
  static const Color primaryBlue = Color(0xFF0B4F9C);
  static const Color primaryBlueDark = Color(0xFF083A73);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFF4F6F9);
  static const Color textDark = Color(0xFF111827);
  static const Color textMuted = Color(0xFF374151);
  static const Color borderColor = Color(0xFF9CA3AF);

  // High-contrast amber warning banner (black text on bright amber).
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color warningAmberLight = Color(0xFFFEF3C7);
  static const Color warningBorder = Color(0xFFB45309);

  // Error colors with high contrast.
  static const Color errorRed = Color(0xFFB91C1C);
  static const Color errorBackground = Color(0xFFFEE2E2);

  // Minimum accessible touch target size recommended by Android.
  static const double minTouchTarget = 48.0;
  static const double primaryButtonHeight = 60.0;

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: primaryBlue,
      onPrimary: Colors.white,
      secondary: Color(0xFF1E3A5F),
      onSecondary: Colors.white,
      error: errorRed,
      onError: Colors.white,
      surface: surfaceWhite,
      onSurface: textDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        iconTheme: IconThemeData(color: Colors.white, size: 28),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: textDark,
          height: 1.2,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textDark,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textDark,
        ),
        bodyLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w400,
          color: textDark,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: textMuted,
          height: 1.4,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, primaryButtonHeight),
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, primaryButtonHeight),
          foregroundColor: primaryBlue,
          side: const BorderSide(color: primaryBlue, width: 2),
          textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderColor, width: 1.2),
        ),
      ),
    );
  }
}
